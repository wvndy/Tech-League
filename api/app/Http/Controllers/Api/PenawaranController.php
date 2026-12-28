<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPenawaran;
use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Http\Resources\ProdukResource;
use App\Models\AuditLog;
use App\Models\Pemberitahuan;
use App\Models\Penawaran;
use App\Models\Produk;
use App\Models\User;
use App\Support\JawabanPenawaran;
use App\Support\RencanaPesanan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

/** Penawaran dari sisi pembeli. */
class PenawaranController extends Controller
{
    private const MIN_JUMLAH = 10;

    /** Harga tawaran paling rendah, dibanding harga jual. */
    private const MIN_PERSEN = 60;

    private const TAMPIL_HARI = 7;

    public function index(Request $request): JsonResponse
    {
        return $this->daftar($request->user());
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'produk_id' => ['required', 'integer', 'exists:produk,id'],
            'jumlah' => ['required', 'numeric', 'decimal:0,2'],
            'harga' => ['required', 'integer'],
        ]);

        DB::transaction(function () use ($request, $data) {
            // Mengunci pengguna supaya ketukan ganda tidak membuat dua penawaran.
            $user = User::lockForUpdate()->findOrFail($request->user()->id);
            $produk = Produk::findOrFail($data['produk_id']);
            abort_unless($produk->bisaDibeli(), 409, 'Barang ini sudah tidak tersedia.');
            $aktif = Penawaran::where('pembeli_id', $user->id)->where('produk_id', $produk->id)
                ->where(fn ($q) => $q->where('status', StatusPenawaran::Menunggu)->orWhere(fn ($q) => $q->mengikat()))->exists();
            abort_if($aktif, 409, 'Kamu masih punya penawaran untuk barang ini. Lihat di tab Pesanan.');

            $min = (int) ceil($produk->harga * self::MIN_PERSEN / 100);
            $galat = array_filter([
                'jumlah' => match (true) {
                    $produk->stok < self::MIN_JUMLAH => 'Stoknya terlalu sedikit untuk ditawar.',
                    $data['jumlah'] < self::MIN_JUMLAH || $data['jumlah'] > $produk->stok => 'Minimal '.self::MIN_JUMLAH.', paling banyak stok '.RencanaPesanan::angka($produk->stok)." {$produk->satuan}.",
                    $produk->satuan !== 'kg' && $data['jumlah'] != floor($data['jumlah']) => "Dijual utuh per {$produk->satuan}.",
                    default => null,
                },
                'harga' => $data['harga'] < $min || $data['harga'] > $produk->harga
                    ? 'Isi antara Rp'.number_format($min, 0, ',', '.').' dan Rp'.number_format($produk->harga, 0, ',', '.').'.'
                    : null,
            ]);
            if ($galat) {
                throw ValidationException::withMessages($galat);
            }

            $p = $produk->penawaran()->create([
                'pembeli_id' => $user->id,
                'jumlah' => $data['jumlah'],
                'harga' => $data['harga'],
                'status' => StatusPenawaran::Menunggu,
                'pembeli_jumlah_pesanan' => $user->pesanan()->where('status', StatusPesanan::Selesai)->count(),
            ]);
            AuditLog::catat($user, 'penawaran.dibuat', "Penawaran untuk {$produk->nama}", $p, ['jumlah' => $p->jumlah, 'harga' => $p->harga]);
            Pemberitahuan::untuk($produk->penjual->user_id, 'Penawaran baru', "{$user->name} menawar {$produk->nama}, ".RencanaPesanan::angka($p->jumlah)." {$produk->satuan}.", 'tag', '/toko/penawaran');
        });

        return $this->daftar($request->user())->setStatusCode(201);
    }

    public function batal(Request $request, Penawaran $penawaran): JsonResponse
    {
        return $this->ubah($request->user(), $penawaran, StatusPenawaran::Menunggu, StatusPenawaran::Batal);
    }

    public function tolak(Request $request, Penawaran $penawaran): JsonResponse
    {
        return $this->ubah($request->user(), $penawaran, StatusPenawaran::Balik, StatusPenawaran::Tolak);
    }

    /** Menerima tawar balik. Barangnya masuk keranjang dengan harga sepakat. */
    public function terima(Request $request, Penawaran $penawaran): JsonResponse
    {
        return $this->ubah($request->user(), $penawaran, StatusPenawaran::Balik, StatusPenawaran::Sepakat, function (Penawaran $p) {
            abort_if($p->kedaluwarsa(), 409, 'Tawar balik ini sudah kedaluwarsa.');
            abort_unless($p->produk->bisaDibeli() && $p->jumlah <= $p->produk->stok, 409, 'Stoknya sudah tidak cukup.');
            JawabanPenawaran::masukKeranjang($p);
        });
    }

    private function ubah(User $user, Penawaran $penawaran, StatusPenawaran $dari, StatusPenawaran $ke, ?callable $kerja = null): JsonResponse
    {
        Gate::authorize('update', $penawaran);
        DB::transaction(function () use ($user, $penawaran, $dari, $ke, $kerja) {
            $p = Penawaran::with('produk')->lockForUpdate()->findOrFail($penawaran->id);
            if ($p->status === $ke) {
                return;
            }
            abort_unless($p->status === $dari, 409, 'Status penawaran ini sudah berubah. Muat ulang dulu.');
            $kerja && $kerja($p);
            $p->update(['status' => $ke, 'dijawab_pada' => now()]);
            AuditLog::catat($user, "penawaran.{$ke->value}", "Penawaran untuk {$p->produk->nama}", $p);
            if ($ke !== StatusPenawaran::Batal) {
                $hasil = $ke === StatusPenawaran::Sepakat ? 'menerima' : 'menolak';
                Pemberitahuan::untuk($p->produk->penjual->user_id, 'Tawar balikmu dijawab', "{$user->name} {$hasil} tawar balik {$p->produk->nama}.", 'tag', '/toko/penawaran');
            }
        });

        return $this->daftar($user);
    }

    private function daftar(User $user): JsonResponse
    {
        $daftar = Penawaran::where('pembeli_id', $user->id)
            ->where('status', '!=', StatusPenawaran::Batal)->whereNull('pesanan_id')
            ->where(fn ($q) => $q->where('status', StatusPenawaran::Menunggu)->orWhere('updated_at', '>', now()->subDays(self::TAMPIL_HARI)))
            ->with(array_map(fn ($r) => "produk.{$r}", ProdukResource::RELASI))
            ->latest('id')->limit(20)->get();

        return response()->json(['data' => $daftar->map(fn (Penawaran $p) => [
            'id' => $p->id,
            'produk' => new ProdukResource($p->produk),
            'jumlah' => $p->jumlah,
            'harga' => $p->harga,
            'harga_balik' => $p->harga_balik,
            'status' => $p->kedaluwarsa() ? 'kedaluwarsa' : $p->status->value,
        ])]);
    }
}

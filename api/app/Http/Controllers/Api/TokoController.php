<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Http\Resources\PengirimanResource;
use App\Http\Resources\ProdukResource;
use App\Models\AuditLog;
use App\Models\Pemberitahuan;
use App\Models\Pengiriman;
use App\Models\PesananItem;
use App\Models\Produk;
use App\Models\User;
use App\Support\JawabanPenawaran;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

/** Beranda dan stok penjual. */
class TokoController extends Controller
{
    public function beranda(Request $request): JsonResponse
    {
        $user = $request->user();
        $produk = $this->milik($user);
        $uang = fn (array $status) => (int) PesananItem::whereRelation('penjual', 'user_id', $user->id)
            ->whereHas('pesanan', fn ($q) => $q->whereIn('status', $status))->sum('subtotal');

        // Produk dengan permintaan terbanyak ditampilkan di kartu utama.
        $ditawar = $produk->map(fn (Produk $p) => ['produk' => $p, 'menunggu' => JawabanPenawaran::menunggu($p)])
            ->filter(fn ($d) => $d['menunggu']->isNotEmpty())->sortByDesc(fn ($d) => $d['menunggu']->sum('jumlah'))->first();

        return response()->json([
            'nama' => $user->name,
            // Pesan dari admin selama seminggu terakhir.
            'pemberitahuan' => Pemberitahuan::where('user_id', $user->id)->where('created_at', '>=', now()->subWeek())->latest('id')->limit(3)->get(['judul', 'isi']),
            'penawaran' => $ditawar ? [
                'nama' => $ditawar['produk']->nama,
                'satuan' => $ditawar['produk']->satuan,
                'banyak' => $ditawar['menunggu']->count(),
                'diminta' => $ditawar['menunggu']->sum('jumlah'),
                'stok_bebas' => JawabanPenawaran::stokBebas($ditawar['produk']),
            ] : null,
            'kirim' => PengirimanResource::collection(
                Pengiriman::untukToko($user)->belumSampai()->with(PengirimanResource::RELASI)->oldest('id')->limit(5)->get(),
            ),
            'produk' => ProdukResource::collection($produk),
            'uang' => [
                'cair' => $uang([StatusPesanan::Selesai]),
                'ditahan' => $uang(StatusPesanan::ditahan()),
            ],
        ]);
    }

    public function produk(Request $request): AnonymousResourceCollection
    {
        return ProdukResource::collection($this->milik($request->user()));
    }

    public function stok(Request $request, Produk $produk): ProdukResource
    {
        Gate::authorize('update', $produk);
        $data = $request->validate([
            'stok' => ['required', 'numeric', 'decimal:0,2', 'between:0,99999'],
            'dari' => ['required', 'numeric'],
        ]);

        DB::transaction(function () use ($request, $produk, $data) {
            $p = Produk::lockForUpdate()->findOrFail($produk->id);
            // Stok bisa berkurang karena pesanan sejak layar dibuka. Jangan ditimpa diam-diam.
            abort_if($p->stok !== (float) $data['dari'], 409, 'Stok berubah karena ada pesanan masuk. Periksa lagi angkanya.');
            if ($p->satuan !== 'kg' && $data['stok'] != floor($data['stok'])) {
                throw ValidationException::withMessages(['stok' => "Isi angka bulat per {$p->satuan}."]);
            }
            $p->update(['stok' => $data['stok']]);
            AuditLog::catat($request->user(), 'produk.stok', "Stok {$p->nama} diubah", $p, ['dari' => (float) $data['dari'], 'ke' => $p->stok]);
        });

        return new ProdukResource($produk->refresh()->load(ProdukResource::RELASI));
    }

    /** Ongkos antar toko ini. Berlaku untuk pesanan berikutnya. */
    public function ongkir(Request $request): JsonResponse
    {
        $data = $request->validate(
            ['ongkir' => ['required', 'integer', 'min:0', 'max:200000']],
            ['ongkir.*' => 'Ongkos antar antara Rp0 dan Rp200.000.'],
        );
        $request->user()->penjual()->firstOrFail()->update($data);

        return response()->json($data);
    }

    /** @return Collection<int, Produk> */
    private function milik(User $user): Collection
    {
        return Produk::whereRelation('penjual', 'user_id', $user->id)->where('aktif', true)->with(ProdukResource::RELASI)->orderBy('id')->get();
    }
}

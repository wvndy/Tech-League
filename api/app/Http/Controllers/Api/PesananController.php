<?php

namespace App\Http\Controllers\Api;

use App\Enums\JenisKasus;
use App\Enums\Kurir;
use App\Enums\MetodeBayar;
use App\Enums\StatusKasus;
use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
use App\Exceptions\RencanaDitolak;
use App\Http\Controllers\Controller;
use App\Http\Resources\PesananResource;
use App\Models\AuditLog;
use App\Models\Kasus;
use App\Models\KeranjangItem;
use App\Models\Pesanan;
use App\Models\User;
use App\Support\Foto;
use App\Support\RencanaPesanan;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/** Dari keranjang sampai barang diterima. Pembayaran dan kurir adalah simulasi. */
class PesananController extends Controller
{
    private const TAWARAN_HARI = 3;

    /** Rincian sebelum pesanan dibuat. Tidak menyimpan apa pun. */
    public function checkout(Request $request): JsonResponse
    {
        $pilih = $this->pilihan($request);
        $rencana = $this->rencana($request->user(), $pilih);

        return response()->json([
            ...collect($rencana)->only(['tanggal', 'slot', 'kurir', 'pilihan_kurir', 'subtotal', 'ongkir', 'biaya_layanan', 'total']),
            'hemat' => $rencana['total_acuan'] - $rencana['subtotal'],
            'item' => array_map(fn ($i) => collect($i)->only(['nama', 'satuan', 'jumlah', 'subtotal'])->all(), $rencana['item']),
            'waktu' => RencanaPesanan::labelWaktu($rencana['kirim_mulai'], $rencana['kirim_selesai']),
            'pilihan_waktu' => RencanaPesanan::pilihanWaktu(
                CarbonImmutable::tomorrow(),
                CarbonImmutable::today()->addDays(self::TAWARAN_HARI)->min($rencana['layak_sampai']),
            ),
        ]);
    }

    /** Menekan "Pilih pembayaran" adalah persetujuan pengguna. Totalnya harus sama dengan yang dilihat. */
    public function store(Request $request): JsonResponse
    {
        $pilih = $this->pilihan($request, wajib: true);
        $dilihat = $request->validate(['total' => ['required', 'integer']])['total'];

        $pesanan = DB::transaction(function () use ($request, $pilih, $dilihat) {
            // Mengunci pengguna supaya ketukan ganda tidak membuat dua pesanan dari keranjang yang sama.
            $user = User::lockForUpdate()->findOrFail($request->user()->id);
            abort_unless($user->alamat()->where('utama', true)->exists(), 422, 'Tambah alamat pengiriman dulu.');
            $rencana = $this->rencana($user, $pilih, kunci: true);
            abort_if($rencana['total'] !== $dilihat, 409, 'Harga atau isi keranjang berubah. Periksa lagi totalnya.');

            $pesanan = Pesanan::buat($user, $rencana);
            // Harga sepakat hanya berlaku untuk satu pesanan.
            KeranjangItem::where('user_id', $user->id)->with('penawaran')->get()->each(fn (KeranjangItem $i) => $i->kesepakatan()?->update(['pesanan_id' => $pesanan->id]));
            KeranjangItem::where('user_id', $user->id)->whereIn('produk_id', array_column($rencana['item'], 'produk_id'))->delete();
            AuditLog::catat($user, 'pesanan.dibuat', "Pesanan {$pesanan->kode} dari keranjang", $pesanan, ['total' => $pesanan->total]);

            return $pesanan;
        });

        return $this->tampil($pesanan)->response()->setStatusCode(201);
    }

    public function index(Request $request): AnonymousResourceCollection
    {
        $status = $request->validate(['status' => ['nullable', Rule::in(['berjalan', 'selesai'])]])['status'] ?? null;

        return PesananResource::collection(
            $request->user()->pesanan()->with(PesananResource::RELASI)
                ->when($status === 'berjalan', fn ($q) => $q->whereNotIn('status', StatusPesanan::tutup()))
                ->when($status === 'selesai', fn ($q) => $q->whereIn('status', StatusPesanan::tutup()))
                ->latest('id')->limit(50)->get(),
        );
    }

    public function show(Pesanan $pesanan): PesananResource
    {
        Gate::authorize('view', $pesanan);

        return $this->tampil($pesanan);
    }

    public function bayar(Request $request, Pesanan $pesanan): PesananResource
    {
        $data = $request->validate([
            'metode' => ['required', Rule::enum(MetodeBayar::class)],
            'total' => ['required', 'integer'],
        ]);
        $metode = MetodeBayar::from($data['metode']);

        return $this->ubah($pesanan, function (Pesanan $pesanan) use ($request, $metode, $data) {
            if (! in_array($pesanan->status, [StatusPesanan::MenungguPembayaran, StatusPesanan::Dibatalkan], true)) {
                return; // Sudah dibayar. Ketukan kedua tidak membayar lagi.
            }
            abort_if(
                $pesanan->status === StatusPesanan::Dibatalkan || $pesanan->bayar_sebelum->isPast(),
                409, 'Batas waktu bayar sudah lewat, jadi pesanan ini batal.',
            );
            abort_if($data['total'] !== $pesanan->total, 409, 'Total pembayaran tidak cocok. Muat ulang pesanan ini.');
            abort_unless($metode->terhubung(), 422, "{$metode->label()} belum terhubung, jadi pembayaran tidak diproses. Pilih metode lain.");

            $alamat = $pesanan->alamat_kirim ?? $request->user()->alamat()->where('utama', true)->value('alamat');
            abort_if($alamat === null, 422, 'Tambah alamat pengiriman dulu.');

            $pesanan->update(['status' => StatusPesanan::Dibayar, 'metode_bayar' => $metode, 'dibayar_pada' => now(), 'alamat_kirim' => $alamat]);
            AuditLog::catat($request->user(), 'pesanan.dibayar', "Pembayaran simulasi {$pesanan->kode} lewat {$metode->label()}", $pesanan, ['total' => $pesanan->total]);
        });
    }

    /** Pengganti kurir sungguhan: memajukan pesanan satu tahap, dari dibayar sampai tiba. */
    public function simulasiKurir(Request $request, Pesanan $pesanan): PesananResource
    {
        // Tahap yang dilihat pengguna, supaya ketukan ganda tidak melompati satu tahap.
        $dari = $request->validate(['dari' => ['required', Rule::enum(StatusPesanan::class)]])['dari'];

        return $this->ubah($pesanan, function (Pesanan $pesanan) use ($dari) {
            if ($pesanan->status->value !== $dari) {
                return;
            }
            $baru = match ($pesanan->status) {
                StatusPesanan::Dibayar => StatusPesanan::Diproses,
                StatusPesanan::Diproses => StatusPesanan::Dikirim,
                StatusPesanan::Dikirim => StatusPesanan::Tiba,
                default => abort(409, 'Pesanan ini tidak sedang diantar.'),
            };
            foreach ($pesanan->pengiriman()->get() as $k) {
                match ($baru) {
                    // Penjual yang sudah mengisi resi sendiri tidak ditimpa.
                    StatusPesanan::Dikirim => $k->status === StatusPengiriman::Menunggu
                        ? $k->update(['status' => StatusPengiriman::Dikirim, 'dikirim_pada' => now(), 'resi' => 'SIM-'.Str::upper(Str::random(8))])
                        : null,
                    StatusPesanan::Tiba => $k->update(['status' => StatusPengiriman::Tiba, 'tiba_pada' => now()]),
                    default => null,
                };
            }
            $pesanan->update(['status' => $baru]);
            AuditLog::catat(null, 'pesanan.simulasi_kurir', "Kurir simulasi: {$pesanan->kode} {$baru->label()}", $pesanan);
        });
    }

    public function terima(Request $request, Pesanan $pesanan): PesananResource
    {
        Gate::authorize('update', $pesanan);
        $request->validate([
            'foto' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'dingin' => ['accepted'],
            'berat' => ['accepted'],
        ], [
            'dingin.accepted' => 'Jangan konfirmasi jika barang tidak sesuai. Dana tetap ditahan.',
            'berat.accepted' => 'Jangan konfirmasi jika barang tidak sesuai. Dana tetap ditahan.',
        ]);

        return $this->ubah($pesanan, function (Pesanan $pesanan) use ($request) {
            if ($pesanan->status === StatusPesanan::Selesai) {
                return;
            }
            abort_unless($pesanan->status === StatusPesanan::Tiba, 409, 'Barang belum tiba, jadi belum bisa dikonfirmasi.');
            abort_if($pesanan->laporan()->exists(), 409, 'Laporanmu sedang ditinjau admin. Dana tetap ditahan.');

            $foto = Storage::disk('local')->putFile("bukti/{$pesanan->id}", $request->file('foto'));
            $pesanan->update(['status' => StatusPesanan::Selesai, 'selesai_pada' => now(), 'foto_terima' => $foto]);
            AuditLog::catat($request->user(), 'pesanan.selesai', "Barang {$pesanan->kode} diterima, dana simulasi cair ke penjual", $pesanan, ['total' => $pesanan->total]);
        });
    }

    /** Pembeli melaporkan masalah. Dana tetap ditahan sampai admin memutuskan. */
    public function lapor(Request $request, Pesanan $pesanan): PesananResource
    {
        Gate::authorize('update', $pesanan);
        $data = $request->validate([
            'alasan' => ['required', Rule::in(Kasus::ALASAN_LAPOR)],
            'keterangan' => ['required', 'string', 'min:10', 'max:500'],
            'foto' => ['required', ...Foto::ATURAN],
        ], [
            'keterangan.*' => 'Jelaskan masalahnya, 10 sampai 500 huruf.',
            'foto.required' => 'Ambil foto buktinya dulu.',
            'foto.dimensions' => 'Foto terlalu besar. Paling besar 4000 x 4000 piksel.',
        ]);
        $foto = Foto::bersihkan($data['foto']);

        return $this->ubah($pesanan, function (Pesanan $pesanan) use ($request, $data, $foto) {
            if ($pesanan->laporan()->exists()) {
                return; // Ketukan kedua tidak membuat dua laporan.
            }
            abort_unless($pesanan->status === StatusPesanan::Tiba, 409, 'Masalah bisa dilaporkan setelah barang tiba.');

            $letak = "bukti/{$pesanan->id}/".Str::uuid().'.jpg';
            Storage::disk('local')->put($letak, $foto);
            $kasus = $pesanan->laporan()->create([
                'jenis' => JenisKasus::Sengketa,
                'judul' => 'Laporan pembeli: '.mb_strtolower($data['alasan']),
                'ringkasan' => Str::limit("{$pesanan->kode}, ".$pesanan->item->pluck('nama')->unique()->implode(', '), 200),
                'tingkat' => 'tinggi',
                'status' => StatusKasus::Baru,
                'pelapor_id' => $request->user()->id,
                'keluhan' => $data['keterangan'],
                'foto' => $letak,
            ]);
            AuditLog::catat($request->user(), 'kasus.dilaporkan', "Masalah dilaporkan untuk {$pesanan->kode}", $kasus);
        });
    }

    /** Memasukkan lagi barangnya ke keranjang, sebanyak stok yang ada. */
    public function beliLagi(Request $request, Pesanan $pesanan): JsonResponse
    {
        Gate::authorize('update', $pesanan);

        $masuk = 0;
        $sepakat = KeranjangItem::where('user_id', $request->user()->id)->with('penawaran')->get()->filter->kesepakatan()->pluck('produk_id');
        foreach ($pesanan->item()->with('produk')->get() as $item) {
            if ($sepakat->contains($item->produk_id)) {
                $masuk++; // Sudah ada di keranjang dengan harga sepakat.
            } elseif ($item->produk->bisaDibeli()) {
                KeranjangItem::updateOrCreate(
                    ['user_id' => $request->user()->id, 'produk_id' => $item->produk_id],
                    ['jumlah' => min($item->jumlah, $item->produk->stok)],
                );
                $masuk++;
            }
        }
        abort_if($masuk === 0, 409, 'Barang dari pesanan ini sedang tidak tersedia.');

        return response()->json(['masuk' => $masuk, 'semua' => $pesanan->item()->count()]);
    }

    /** Semua perubahan status lewat sini: pemilik diperiksa, baris dikunci, lalu dibaca ulang. */
    private function ubah(Pesanan $pesanan, callable $kerja): PesananResource
    {
        Gate::authorize('update', $pesanan);
        DB::transaction(fn () => $kerja(Pesanan::lockForUpdate()->findOrFail($pesanan->id)));

        return $this->tampil($pesanan);
    }

    private function tampil(Pesanan $pesanan): PesananResource
    {
        return new PesananResource($pesanan->refresh()->load(PesananResource::RELASI));
    }

    private function pilihan(Request $request, bool $wajib = false): array
    {
        $ada = $wajib ? 'required' : 'nullable';

        return $request->validate([
            'tanggal' => [$ada, 'date_format:Y-m-d'],
            'slot' => [$ada, Rule::in(array_keys(RencanaPesanan::SLOT))],
            'kurir' => ['nullable', Rule::enum(Kurir::class)],
        ]);
    }

    private function rencana(User $user, array $pilih, bool $kunci = false): array
    {
        $item = KeranjangItem::where('user_id', $user->id)->with('penawaran')->orderBy('id')->get();
        abort_if($item->isEmpty(), 422, 'Keranjang masih kosong.');

        try {
            return RencanaPesanan::susun(
                $item->map->only(['produk_id', 'jumlah'])->all(),
                $pilih['tanggal'] ?? today()->addDay()->toDateString(),
                $pilih['slot'] ?? 'pagi',
                isset($pilih['kurir']) ? Kurir::from($pilih['kurir']) : null,
                $kunci,
                $item->mapWithKeys(fn (KeranjangItem $i) => [$i->produk_id => $i->kesepakatan()?->hargaSepakat()])->filter()->all(),
            );
        } catch (RencanaDitolak $e) {
            abort(422, $e->getMessage());
        }
    }
}

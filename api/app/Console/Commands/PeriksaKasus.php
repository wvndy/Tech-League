<?php

namespace App\Console\Commands;

use App\Enums\JenisKasus;
use App\Enums\StatusKasus;
use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
use App\Models\AuditLog;
use App\Models\Kasus;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Support\DataContoh;
use App\Support\RencanaPesanan;
use Illuminate\Console\Command;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/** Mencari yang janggal dengan aturan tetap, tanpa model AI. Agen baru bekerja saat admin membuka kasusnya. */
class PeriksaKasus extends Command
{
    /** Sama dengan harga tertinggi yang boleh dipasang lewat agen listing. */
    private const BATAS_HARGA = 1.3;

    private const TERTAHAN_JAM = 24;

    protected $signature = 'jala:periksa-kasus';

    protected $description = 'Cari harga, stok, dan pesanan yang janggal, lalu buat kasusnya';

    public function handle(): int
    {
        DB::transaction(function () {
            $produk = Produk::tersedia()->with(['acuan', 'penjual'])->orderBy('id')->get();
            $pesanan = Pesanan::whereIn('status', [StatusPesanan::Dibayar, StatusPesanan::Diproses])->orderBy('id')->get();

            $temuan = collect()
                ->concat($produk->filter(fn (Produk $p) => $p->hargaAcuan() && $p->harga > $p->hargaAcuan() * self::BATAS_HARGA)->map(fn (Produk $p) => [
                    'jenis' => JenisKasus::Harga, 'produk_id' => $p->id, 'pesanan_id' => null, 'tingkat' => 'tinggi', 'is_contoh' => $p->is_contoh,
                    'judul' => 'Harga '.mb_strtolower($p->nama).' jauh di atas acuan', 'ringkasan' => "{$p->nama}, {$p->penjual->nama}",
                ]))
                ->concat($produk->filter(fn (Produk $p) => $p->layak_sampai->lte(today()->addDay()))->map(fn (Produk $p) => [
                    'jenis' => JenisKasus::Kedaluwarsa, 'produk_id' => $p->id, 'pesanan_id' => null, 'tingkat' => 'sedang', 'is_contoh' => $p->is_contoh,
                    'judul' => "{$p->nama} mendekati kedaluwarsa", 'ringkasan' => "{$p->penjual->nama}, sisa ".RencanaPesanan::angka($p->stok)." {$p->satuan}",
                ]))
                ->concat($this->tertahan()->map(fn (Pesanan $p) => [
                    'jenis' => JenisKasus::Pengiriman, 'produk_id' => null, 'pesanan_id' => $p->id, 'tingkat' => 'tinggi', 'is_contoh' => $p->kode === DataContoh::KODE_TERTAHAN,
                    'judul' => 'Pesanan tertahan di Diproses', 'ringkasan' => "{$p->kode}, sudah ".(int) $p->dibayar_pada->diffInHours(now()).' jam',
                ]));

            $baru = $this->simpan($temuan);
            AuditLog::catat(null, 'kasus.pemeriksaan', "Memeriksa {$produk->count()} produk dan {$pesanan->count()} pesanan berjalan, {$baru} kasus baru", null, ['produk' => $produk->count(), 'pesanan' => $pesanan->count()]);
        });

        return self::SUCCESS;
    }

    /** Sudah dibayar, jadwal antarnya lewat, tetapi penjual belum berangkat. */
    private function tertahan(): Collection
    {
        return Pesanan::whereIn('status', [StatusPesanan::Dibayar, StatusPesanan::Diproses])
            ->where('dibayar_pada', '<=', now()->subHours(self::TERTAHAN_JAM))->where('kirim_mulai', '<=', now())
            ->whereRelation('pengiriman', 'status', StatusPengiriman::Menunggu)->orderBy('id')->get();
    }

    /** @return int banyak kasus baru */
    private function simpan(Collection $temuan): int
    {
        $kunci = fn ($k) => $k['jenis']->value.':'.($k['produk_id'] ?? $k['pesanan_id']);
        $terbuka = Kasus::where('jenis', '!=', JenisKasus::Sengketa)->where('status', '!=', StatusKasus::Selesai)->lockForUpdate()->get()->keyBy($kunci);
        $selesaiHariIni = Kasus::where('status', StatusKasus::Selesai)->where('updated_at', '>=', today())->get()->keyBy($kunci);
        $temuan = $temuan->keyBy($kunci);

        // Sebabnya sudah hilang, misalnya penjual sudah berangkat.
        $terbuka->diffKeys($temuan)->each(function (Kasus $k) {
            $k->tutupUsulan(null);
            $k->update(['status' => StatusKasus::Selesai]);
        });
        // Kasus yang dipantau dibuka lagi keesokan harinya jika masih terjadi.
        $terbuka->intersectByKeys($temuan)->filter(fn (Kasus $k) => $k->arahan === 'pantau' && $k->updated_at->lt(today()))
            ->each(fn (Kasus $k) => $k->update(['status' => StatusKasus::Baru, 'arahan' => null]));

        // Sisa stok dan lama tertahan di ringkasan mengikuti keadaan terbaru.
        $terbuka->intersectByKeys($temuan)->where('status', StatusKasus::Baru)->each(fn (Kasus $k) => $k->update(['ringkasan' => $temuan[$kunci($k)]['ringkasan']]));

        $baru = $temuan->diffKeys($terbuka)->diffKeys($selesaiHariIni);
        $baru->each(fn (array $t) => Kasus::create([...$t, 'status' => StatusKasus::Baru]));

        return $baru->count();
    }
}

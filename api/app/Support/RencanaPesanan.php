<?php

namespace App\Support;

use App\Enums\Kurir;
use App\Exceptions\RencanaDitolak;
use App\Models\Produk;
use Carbon\CarbonImmutable;

/**
 * Satu-satunya tempat pesanan dihitung, baik dari agen maupun dari keranjang.
 * Dipakai saat draf ditampilkan dan sekali lagi saat pesanan dibuat. Harga, stok, dan masa layak selalu dari database.
 */
class RencanaPesanan
{
    public const SLOT = ['pagi' => ['07:00', '09:00'], 'sore' => ['15:00', '17:00']];

    public const MAKS_HARI = 14;

    private const BIAYA_LAYANAN = 2000;

    /**
     * @param  list<array{produk_id: int, jumlah: float}>  $item
     * @param  ?Kurir  $kurir  kosong berarti server yang memilih
     * @param  array<int, int>  $hargaSepakat  harga dari penawaran yang disetujui penjual, per id produk
     * @param  bool  $kunci  kunci baris produk, hanya di dalam transaksi
     */
    public static function susun(array $item, string $tanggal, string $slot, ?Kurir $kurir = null, bool $kunci = false, array $hargaSepakat = []): array
    {
        $kirim = CarbonImmutable::parse($tanggal)->startOfDay();
        if ($kirim->lte(today()) || $kirim->gt(today()->addDays(self::MAKS_HARI))) {
            throw new RencanaDitolak('Tanggal kirim paling cepat besok dan paling lama '.self::MAKS_HARI.' hari lagi.');
        }

        $jumlah = [];
        foreach ($item as $i) {
            $jumlah[$i['produk_id']] = round(($jumlah[$i['produk_id']] ?? 0) + $i['jumlah'], 2);
        }

        $produk = Produk::whereKey(array_keys($jumlah))
            ->orderBy('id')
            ->when($kunci, fn ($q) => $q->lockForUpdate())
            ->with(['acuan', 'penjual'])
            ->get()
            ->keyBy('id');

        $masalah = [];
        $baris = [];
        foreach ($jumlah as $id => $n) {
            $p = $produk[$id] ?? null;
            $nama = $p ? "{$p->nama} dari {$p->penjual->nama}" : null;
            $salah = match (true) {
                ! $p => "Produk {$id} tidak ditemukan.",
                ! $p->bisaDibeli() => "{$nama} sudah tidak tersedia.",
                $n <= 0 => "Jumlah {$nama} harus lebih dari 0.",
                $p->satuan !== 'kg' && $n != floor($n) => "{$nama} dijual utuh per {$p->satuan}.",
                $n > $p->stok => "Stok {$nama} tinggal ".self::angka($p->stok)." {$p->satuan}.",
                $p->layak_sampai->lt($kirim) => "{$nama} hanya layak sampai {$p->layak_sampai->translatedFormat('l j M')}.",
                default => null,
            };
            if ($salah) {
                $masalah[] = $salah;

                continue;
            }
            $harga = $hargaSepakat[$p->id] ?? $p->harga;
            $baris[] = [
                'produk_id' => $p->id,
                'penjual_id' => $p->penjual_id,
                'komoditas' => $p->komoditas,
                'nama' => $p->nama,
                'satuan' => $p->satuan,
                'jumlah' => $n,
                'harga' => $harga,
                'harga_acuan' => $p->hargaAcuan() ?? $p->harga,
                'subtotal' => (int) round($harga * $n),
            ];
        }
        if ($masalah || ! $baris) {
            throw new RencanaDitolak(implode(' ', $masalah) ?: 'Belum ada barang di draf.');
        }

        $penjual = count(array_unique(array_column($baris, 'penjual_id')));
        // Ikan dan sayur wajib memakai pendingin.
        $dingin = $produk->contains(fn (Produk $p) => $p->kategori !== 'pokok');
        $kg = array_sum(array_map(fn ($b) => $b['jumlah'] * $produk[$b['produk_id']]->isi_kg, $baris));
        $kurir ??= $dingin ? Kurir::Dingin : Kurir::Reguler;
        if ($salah = $kurir->masalah($dingin, $kg)) {
            throw new RencanaDitolak($salah);
        }
        $subtotal = array_sum(array_column($baris, 'subtotal'));
        $ongkir = $kurir->ongkir($penjual);
        [$mulai, $selesai] = self::SLOT[$slot];

        return [
            'tanggal' => $kirim->toDateString(),
            'slot' => $slot,
            'kirim_mulai' => $kirim->setTimeFromTimeString($mulai)->toDateTimeString(),
            'kirim_selesai' => $kirim->setTimeFromTimeString($selesai)->toDateTimeString(),
            'kurir' => $kurir->value,
            'pilihan_kurir' => array_map(fn (Kurir $k) => [
                'kode' => $k->value,
                'nama' => $k->label(),
                'keterangan' => $k->masalah($dingin, $kg) ?? $k->keterangan(),
                'ongkir' => $k->ongkir($penjual),
                'bisa' => $k->masalah($dingin, $kg) === null,
            ], Kurir::cases()),
            'layak_sampai' => $produk->min('layak_sampai')->toDateString(),
            'item' => $baris,
            'subtotal' => $subtotal,
            'ongkir' => $ongkir,
            'biaya_layanan' => self::BIAYA_LAYANAN,
            'total' => $subtotal + $ongkir + self::BIAYA_LAYANAN,
            'total_acuan' => (int) array_sum(array_map(fn ($b) => round($b['harga_acuan'] * $b['jumlah']), $baris)),
        ];
    }

    /** Barang yang sama diambil dari lebih dari satu penjual. */
    public static function terpecah(array $rencana): bool
    {
        return collect($rencana['item'])->groupBy('komoditas')->contains(fn ($b) => $b->pluck('penjual_id')->unique()->count() > 1);
    }

    /** @return list<array{tanggal: string, slot: string, label: string}> */
    public static function pilihanWaktu(CarbonImmutable $awal, CarbonImmutable $akhir): array
    {
        $awal = $awal->max(CarbonImmutable::tomorrow());
        $akhir = $akhir->min(CarbonImmutable::today()->addDays(self::MAKS_HARI));
        $pilihan = [];
        for ($hari = $awal; $hari->lte($akhir); $hari = $hari->addDay()) {
            foreach (self::SLOT as $slot => [$mulai, $selesai]) {
                $tanggal = $hari->toDateString();
                $pilihan[] = ['tanggal' => $tanggal, 'slot' => $slot, 'label' => self::labelWaktu("{$tanggal} {$mulai}", "{$tanggal} {$selesai}")];
            }
        }

        return $pilihan;
    }

    /** Contoh: "Jumat 1 Jan, 07.00 sampai 09.00". */
    public static function labelWaktu(string $mulai, string $selesai): string
    {
        return CarbonImmutable::parse($mulai)->translatedFormat('l j M, H.i').' sampai '.CarbonImmutable::parse($selesai)->format('H.i');
    }

    public static function angka(float $n): string
    {
        return str_replace('.', ',', (string) $n);
    }
}

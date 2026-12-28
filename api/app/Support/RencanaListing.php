<?php

namespace App\Support;

use App\Exceptions\RencanaDitolak;
use App\Models\HargaAcuan;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;

/**
 * Satu-satunya tempat draf listing dihitung. Jumlah, masa layak, dan harga tidak
 * pernah diambil dari model: semuanya dari jawaban penjual, aturan ini, dan database.
 */
class RencanaListing
{
    /** Isi satu satuan dalam kg, dan kata yang membuktikan penjual menyebutnya. */
    public const SATUAN = [
        'kilogram' => ['isi' => 1, 'label' => 'Kilogram', 'pola' => '/(?<!isi )(?<!isi \d )(?<!isi \d\d )\b(kg|kilo|kilogram)\b/iu'],
        'peti' => ['isi' => 10, 'label' => 'Peti, isi 10 kg', 'pola' => '/\bpeti\b/iu'],
        'ikat' => ['isi' => 5, 'label' => 'Ikat, isi 5 kg', 'pola' => '/\bikat\b/iu'],
    ];

    /** Masa layak dalam hari, dihitung sejak panen atau tangkap. Hari pertama ikut dihitung. */
    public const PENYIMPANAN = [
        'ikan' => ['Es penuh' => 3, 'Es sebagian' => 2, 'Tanpa es' => 1],
        'sayur' => ['Ruang teduh' => 4, 'Ruang dingin' => 7, 'Belum disortir' => 2],
        'pokok' => ['Ruang teduh' => 14, 'Ruang dingin' => 21],
    ];

    /** Perkiraan jam untuk tiap waktu yang disebut penjual. */
    public const WAKTU = ['subuh' => 5, 'pagi' => 8, 'siang' => 12, 'sore' => 16, 'malam' => 20];

    private const KATEGORI = [
        'Cabai Rawit' => 'sayur', 'Cabai Merah Besar' => 'sayur', 'Cabai Merah Keriting' => 'sayur', 'Bawang Merah' => 'sayur',
        'Beras Premium' => 'pokok', 'Telur Ayam' => 'pokok',
        'Ikan Kembung' => 'ikan', 'Ikan Tongkol' => 'ikan', 'Kakap Merah' => 'ikan', 'Selar Kuning' => 'ikan',
    ];

    public const LANGKAH_HARGA = 1000;

    private const MAKS_KG = 10000;

    /** Saran sedikit di bawah acuan, sama dengan contoh di rancangan. */
    private const SARAN = 0.92;

    /** Yang bisa dijual per kg dan punya harga acuan. @return Collection<int, HargaAcuan> */
    public static function komoditas(): Collection
    {
        return HargaAcuan::whereIn('komoditas', array_keys(self::KATEGORI))->where('satuan', 'kg')->orderBy('is_contoh')->orderByDesc('tanggal')->get()->unique('komoditas')->values();
    }

    public static function kategori(string $komoditas): string
    {
        return self::KATEGORI[$komoditas];
    }

    /**
     * @param  array{komoditas: string, jumlah: float|int, satuan: string, penyimpanan: string, tanggal_panen: string, waktu_panen: string, asal?: ?string}  $isi
     * @param  ?int  $harga  pilihan penjual, atau kosong untuk harga saran
     */
    public static function susun(array $isi, ?int $harga = null): array
    {
        $acuan = self::komoditas()->firstWhere('komoditas', $isi['komoditas'])
            ?? throw new RencanaDitolak("{$isi['komoditas']} belum bisa dijual di JALA karena belum punya harga acuan.");
        $kategori = self::kategori($acuan->komoditas);
        $hari = self::PENYIMPANAN[$kategori][$isi['penyimpanan']]
            ?? throw new RencanaDitolak('Penyimpanan untuk '.$acuan->komoditas.' harus salah satu dari: '.implode(', ', array_keys(self::PENYIMPANAN[$kategori])).'.');
        $satuan = self::SATUAN[$isi['satuan']] ?? throw new RencanaDitolak('Satuan harus kilogram, peti, atau ikat.');

        $stok = round($isi['jumlah'] * $satuan['isi'], 2);
        if ($stok <= 0 || $stok > self::MAKS_KG) {
            throw new RencanaDitolak('Jumlah harus lebih dari 0 dan paling banyak '.RencanaPesanan::angka(self::MAKS_KG).' kg.');
        }

        $tanggal = CarbonImmutable::parse($isi['tanggal_panen'])->startOfDay();
        if ($tanggal->isAfter(today())) {
            throw new RencanaDitolak('Tanggal panen atau tangkap tidak boleh di masa depan.');
        }
        $layak = $tanggal->addDays($hari - 1);
        if ($layak->lte(today())) {
            throw new RencanaDitolak("Dengan penyimpanan \"{$isi['penyimpanan']}\", barang ini hanya layak sampai {$layak->translatedFormat('j M')}. Pengiriman JALA paling cepat besok, jadi belum bisa dijual.");
        }

        [$min, $maks] = self::rentang($acuan->harga);
        $saran = self::bulat($acuan->harga * self::SARAN);
        $harga ??= $saran;
        if ($harga < $min || $harga > $maks || $harga % self::LANGKAH_HARGA !== 0) {
            throw new RencanaDitolak('Harga harus kelipatan Rp1.000, dari '.self::rupiah($min).' sampai '.self::rupiah($maks).'.');
        }

        $kata = $kategori === 'ikan' ? 'Ditangkap' : ($kategori === 'sayur' ? 'Dipanen' : 'Disiapkan');
        $asal = filled($isi['asal'] ?? null) ? ", {$isi['asal']}" : '';

        return [
            'isi' => $isi,
            'komoditas' => $acuan->komoditas,
            'kategori' => $kategori,
            'asal_usul' => "{$kata} {$tanggal->translatedFormat('j M')}, {$isi['waktu_panen']}{$asal}",
            // Jam perkiraan tidak boleh melewati sekarang.
            'panen_pada' => min($tanggal->setTime(self::WAKTU[$isi['waktu_panen']], 0), CarbonImmutable::now())->toDateTimeString(),
            'stok' => $stok,
            'penyimpanan' => $isi['penyimpanan'],
            'hari_layak' => $hari,
            'layak_sampai' => $layak->toDateString(),
            'harga' => $harga,
            'harga_saran' => $saran,
            'harga_min' => $min,
            'harga_maks' => $maks,
            'acuan' => [
                'harga' => $acuan->harga,
                'sumber' => $acuan->sumber,
                'tanggal' => $acuan->tanggal->translatedFormat('j M Y'),
                'is_contoh' => $acuan->is_contoh,
            ],
            'hasil' => (int) round($harga * $stok),
        ];
    }

    /** @return array{int, int} */
    private static function rentang(int $acuan): array
    {
        return [(int) ceil($acuan * 0.6 / self::LANGKAH_HARGA) * self::LANGKAH_HARGA, self::bulat($acuan * 1.3)];
    }

    private static function bulat(float $harga): int
    {
        return (int) floor(round($harga / self::LANGKAH_HARGA, 6)) * self::LANGKAH_HARGA;
    }

    private static function rupiah(int $n): string
    {
        return 'Rp'.number_format($n, 0, ',', '.');
    }
}

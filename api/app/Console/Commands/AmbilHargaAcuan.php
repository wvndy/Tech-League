<?php

namespace App\Console\Commands;

use App\Models\HargaAcuan;
use Carbon\CarbonImmutable;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Harga acuan dari Panel Harga Badan Pangan Nasional, tingkat konsumen.
 * Ini data yang dipakai situs panel itu sendiri, tanpa dokumentasi resmi.
 * Jika bentuknya berubah atau tidak terjangkau, harga lama dibiarkan.
 */
class AmbilHargaAcuan extends Command
{
    protected $signature = 'jala:ambil-harga-acuan';

    protected $description = 'Ambil harga konsumen terbaru dari Panel Harga Badan Pangan Nasional';

    /** Nama di Panel Harga => komoditas di JALA. Yang tidak ada di panel tidak punya acuan. */
    private const PADANAN = [
        'Beras Premium' => 'Beras Premium',
        'Bawang Merah' => 'Bawang Merah',
        'Cabai Merah Keriting' => 'Cabai Merah Keriting',
        'Cabai Merah Besar' => 'Cabai Merah Besar',
        'Cabai Rawit Merah' => 'Cabai Rawit',
        'Telur Ayam Ras' => 'Telur Ayam',
        'Ikan Kembung' => 'Ikan Kembung',
        'Ikan Tongkol' => 'Ikan Tongkol',
    ];

    private const BULAN = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

    public function handle(): int
    {
        $daerah = $this->ambil((int) config('services.panel_harga.provinsi'));
        $nasional = $this->ambil(null);
        $tersimpan = 0;

        foreach (self::PADANAN as $diPanel => $komoditas) {
            // Angka daerah didahulukan. Nol berarti daerah itu tidak melapor hari itu.
            // Harga kemarin ikut disimpan, supaya riwayat harga punya isi sejak awal.
            foreach (['kemarin' => 'tanggal_kemarin', 'harga' => 'tanggal'] as $kolom => $tanggal) {
                $sumber = ($daerah[$kolom][$diPanel] ?? 0) > 0 ? $daerah : $nasional;
                $harga = $sumber[$kolom][$diPanel] ?? 0;
                if ($harga <= 0 || $sumber[$tanggal] === null) {
                    continue;
                }

                HargaAcuan::updateOrCreate(
                    ['komoditas' => $komoditas, 'tanggal' => $sumber[$tanggal]],
                    ['harga' => $harga, 'satuan' => 'kg', 'sumber' => 'Panel Harga Badan Pangan Nasional, '.$sumber['wilayah'], 'is_contoh' => false],
                );
                $tersimpan += (int) ($kolom === 'harga');
            }
        }

        if ($tersimpan === 0) {
            $this->error('Tidak ada harga yang bisa diambil. Harga lama tetap dipakai.');

            return self::FAILURE;
        }

        $this->info("$tersimpan harga acuan tersimpan.");

        return self::SUCCESS;
    }

    /** @return ?array{tanggal: CarbonImmutable, tanggal_kemarin: ?CarbonImmutable, wilayah: string, harga: array<string, int>, kemarin: array<string, int>} */
    private function ambil(?int $provinsi): ?array
    {
        try {
            $jawab = Http::acceptJson()->timeout(20)->retry(2, 1000)
                ->get(config('services.panel_harga.url').'/api/front/harga-pangan-informasi', array_filter(['level_harga_id' => 3, 'province_id' => $provinsi]))
                ->json();

            $info = $jawab['request_data'][0];
            $tanggal = $this->tanggal($info['today']);
            if ($tanggal === null) {
                return null;
            }
            $kolom = fn (string $k) => collect($jawab['data'])->mapWithKeys(fn (array $b) => [$b['name'] => (int) round((float) ($b[$k] ?? 0))])->all();

            return [
                'tanggal' => $tanggal,
                'tanggal_kemarin' => isset($info['yesterday']) ? $this->tanggal($info['yesterday']) : null,
                'wilayah' => $provinsi ? $info['nasional'] : 'rata-rata nasional',
                'harga' => $kolom('today'),
                'kemarin' => $kolom('yesterday'),
            ];
        } catch (Throwable $e) {
            report($e);

            return null;
        }
    }

    /** "28 Desember 2026" menjadi tanggal. */
    private function tanggal(string $teks): ?CarbonImmutable
    {
        [$hari, $bulan, $tahun] = explode(' ', $teks);
        $ke = array_search($bulan, self::BULAN, true);

        return $ke === false ? null : CarbonImmutable::create((int) $tahun, $ke + 1, (int) $hari);
    }
}

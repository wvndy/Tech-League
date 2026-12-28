<?php

namespace App\Console\Commands;

use App\Models\Pemberitahuan;
use App\Models\PengingatHarga;
use App\Support\BuktiKasus;
use Illuminate\Console\Command;

class KabariHarga extends Command
{
    /** Turun sebanyak ini dari harga patokan baru dikabari. */
    private const TURUN = 0.95;

    protected $signature = 'jala:kabari-harga';

    protected $description = 'Kabari pembeli yang menunggu harga turun 5%';

    public function handle(): int
    {
        foreach (PengingatHarga::all()->groupBy('komoditas') as $komoditas => $pengingat) {
            $harga = PengingatHarga::termurah($komoditas);
            if ($harga === null) {
                continue;
            }
            foreach ($pengingat->filter(fn (PengingatHarga $p) => $harga <= $p->harga_saat * self::TURUN) as $p) {
                $turun = (int) round(100 - $harga / $p->harga_saat * 100);
                Pemberitahuan::untuk($p->user_id, "{$komoditas} turun {$turun}%", 'Sekarang '.BuktiKasus::rupiah($harga).' per kg di JALA.', 'tag', '/katalog');
                // Kabar berikutnya menunggu turun 5% lagi.
                $p->update(['harga_saat' => $harga]);
            }
        }

        return self::SUCCESS;
    }
}

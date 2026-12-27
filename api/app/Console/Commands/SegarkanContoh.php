<?php

namespace App\Console\Commands;

use App\Models\HargaAcuan;
use App\Models\Produk;
use App\Support\DataContoh;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class SegarkanContoh extends Command
{
    protected $signature = 'jala:segarkan-contoh';

    protected $description = 'Perbarui tanggal dan stok produk contoh serta tanggal harga acuan contoh';

    public function handle(): int
    {
        DB::transaction(function () {
            foreach (DataContoh::PRODUK as $contoh) {
                Produk::where('is_contoh', true)
                    ->where('nama', $contoh['nama'])
                    ->whereRelation('penjual', 'nama', $contoh['penjual'])
                    ->update([...DataContoh::tanggal($contoh), 'stok' => $contoh['stok']]);
            }

            foreach (DataContoh::ACUAN as [$komoditas, $harga, $satuan]) {
                HargaAcuan::firstOrCreate(
                    ['komoditas' => $komoditas, 'tanggal' => today()->startOfDay()],
                    ['harga' => $harga, 'satuan' => $satuan, 'sumber' => 'Data contoh, bukan harga resmi Bapanas', 'is_contoh' => true],
                );
            }
        });

        $this->info('Data contoh sudah diperbarui.');

        return self::SUCCESS;
    }
}

<?php

namespace App\Console\Commands;

use App\Enums\StatusPenawaran;
use App\Models\HargaAcuan;
use App\Models\KeranjangItem;
use App\Models\Penawaran;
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

            // Penawaran contoh dibuka lagi, supaya skenario stok kurang selalu bisa dicoba.
            $contoh = Penawaran::where('is_contoh', true)->where('status', '!=', StatusPenawaran::Menunggu)->where('updated_at', '<', today());
            KeranjangItem::whereIn('penawaran_id', (clone $contoh)->select('id'))->delete();
            $contoh->update(['status' => StatusPenawaran::Menunggu, 'harga_balik' => null, 'dijawab_pada' => null, 'approval_id' => null, 'pesanan_id' => null]);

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

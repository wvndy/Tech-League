<?php

namespace App\Console\Commands;

use App\Enums\JenisKasus;
use App\Enums\StatusKasus;
use App\Enums\StatusPenawaran;
use App\Enums\StatusPengiriman;
use App\Models\Kasus;
use App\Models\KeranjangItem;
use App\Models\Penawaran;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Support\DataContoh;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class SegarkanContoh extends Command
{
    protected $signature = 'jala:segarkan-contoh';

    protected $description = 'Perbarui tanggal dan stok produk contoh';

    public function handle(): int
    {
        DB::transaction(function () {
            foreach (DataContoh::PRODUK as $contoh) {
                Produk::where('is_contoh', true)
                    ->where('nama', $contoh['nama'])
                    ->whereRelation('penjual', 'nama', $contoh['penjual'])
                    ->update([...DataContoh::tanggal($contoh), 'stok' => $contoh['stok'], 'aktif' => true]);
            }

            // Kasus contoh yang sudah diputuskan kemarin dibuka lagi. jala:periksa-kasus menemukannya kembali.
            Kasus::where('is_contoh', true)->where('jenis', '!=', JenisKasus::Sengketa)->where('status', '!=', StatusKasus::Baru)->where('updated_at', '<', today())->delete();
            if ($tertahan = Pesanan::where('kode', DataContoh::KODE_TERTAHAN)->first()) {
                $tertahan->update(DataContoh::tertahan());
                $tertahan->pengiriman()->update(['status' => StatusPengiriman::Menunggu, 'resi' => null, 'dikirim_pada' => null, 'tiba_pada' => null]);
            }

            // Penawaran contoh dibuka lagi, supaya skenario stok kurang selalu bisa dicoba.
            $contoh = Penawaran::where('is_contoh', true)->where('status', '!=', StatusPenawaran::Menunggu)->where('updated_at', '<', today());
            KeranjangItem::whereIn('penawaran_id', (clone $contoh)->select('id'))->delete();
            $contoh->update(['status' => StatusPenawaran::Menunggu, 'harga_balik' => null, 'dijawab_pada' => null, 'approval_id' => null, 'pesanan_id' => null]);
        });

        $this->info('Data contoh sudah diperbarui.');

        return self::SUCCESS;
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** Laporan pengguna atas listing, ulasan, atau pesan chat. */
class LaporanKonten extends Model
{
    public const ALASAN = [
        'produk' => ['Foto tidak sesuai produk', 'Klaim tanpa bukti', 'Harga menyesatkan'],
        'ulasan' => ['Mengajak transaksi di luar JALA', 'Ulasan palsu', 'Kata-kata kasar'],
        'chat' => ['Mengajak bayar di luar JALA', 'Tautan mencurigakan', 'Kata-kata kasar'],
    ];

    protected $table = 'laporan_konten';

    protected $guarded = [];

    protected function casts(): array
    {
        return ['diputus_pada' => 'datetime'];
    }
}

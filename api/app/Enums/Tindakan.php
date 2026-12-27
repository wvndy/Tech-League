<?php

namespace App\Enums;

/** Semua yang bisa diusulkan agen kasus. Di luar daftar ini server menolak. */
enum Tindakan: string
{
    case NonaktifkanProduk = 'nonaktifkan_produk';
    case MintaPerbaikanHarga = 'minta_perbaikan_harga';
    case SarankanPotongan = 'sarankan_potongan';
    case IngatkanKirim = 'ingatkan_kirim';
    case KembalikanDana = 'kembalikan_dana';
    case TeruskanDana = 'teruskan_dana';

    /** @return list<self> */
    public static function untuk(JenisKasus $jenis): array
    {
        return match ($jenis) {
            JenisKasus::Harga => [self::NonaktifkanProduk, self::MintaPerbaikanHarga],
            JenisKasus::Kedaluwarsa => [self::SarankanPotongan, self::NonaktifkanProduk],
            JenisKasus::Pengiriman => [self::IngatkanKirim, self::KembalikanDana],
            JenisKasus::Sengketa => [self::KembalikanDana, self::TeruskanDana],
        };
    }

    public function judul(): string
    {
        return match ($this) {
            self::NonaktifkanProduk => 'Nonaktifkan produk',
            self::MintaPerbaikanHarga => 'Minta penjual memperbaiki harga',
            self::SarankanPotongan => 'Sarankan potongan harga ke penjual',
            self::IngatkanKirim => 'Ingatkan penjual mengirim dan mengisi resi',
            self::KembalikanDana => 'Kembalikan dana ke pembeli',
            self::TeruskanDana => 'Teruskan dana ke penjual',
        };
    }

    public function keterangan(): string
    {
        return match ($this) {
            self::NonaktifkanProduk => 'Produk hilang dari katalog dan tidak bisa dibeli',
            self::MintaPerbaikanHarga, self::IngatkanKirim => 'Pesan tampil di beranda toko penjual',
            self::SarankanPotongan => 'Penjual yang memutuskan',
            self::KembalikanDana => 'Pesanan ditutup, penjual tidak menerima dana',
            self::TeruskanDana => 'Pesanan selesai, laporan ditutup',
        };
    }

    /** Berisiko: memindahkan dana atau menutup penjualan. Wajib dikonfirmasi satu per satu. */
    public function berisiko(): bool
    {
        return in_array($this, [self::NonaktifkanProduk, self::KembalikanDana, self::TeruskanDana], true);
    }
}

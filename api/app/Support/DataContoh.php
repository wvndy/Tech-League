<?php

namespace App\Support;

use Carbon\CarbonImmutable;

/**
 * Data contoh dari docs/jala-ui/sumber/data.js. Semua orang dan transaksi fiktif.
 * Tanggal ditulis sebagai selisih hari dari hari ini, bukan tanggal Desember di prototipe.
 */
class DataContoh
{
    public const SANDI_DEMO = 'contoh1234';

    /** Akun demo, satu untuk tiap peran. Domain .test tidak pernah menerima email sungguhan. */
    public const AKUN = [
        ['peran' => 'pembeli', 'name' => 'Warung Apip', 'email' => 'pembeli@jala.test', 'no_hp' => '081200000001'],
        ['peran' => 'petani', 'name' => 'Pak Darman', 'email' => 'petani@jala.test', 'no_hp' => '081200000002'],
        ['peran' => 'nelayan', 'name' => 'H. Bahar', 'email' => 'nelayan@jala.test', 'no_hp' => '081200000003'],
        ['peran' => 'koperasi', 'name' => 'Koperasi Tani Makmur', 'email' => 'koperasi@jala.test', 'no_hp' => '081200000004'],
        ['peran' => 'admin', 'name' => 'Afif Hamzah', 'email' => 'admin@jala.test', 'no_hp' => '081200000005'],
    ];

    /** Pelengkap cerita. Tidak bisa dipakai masuk karena sandinya acak. */
    public const FIGURAN = [
        ['peran' => 'nelayan', 'name' => 'Pak Samsul', 'email' => 'samsul@jala.test', 'no_hp' => '081200000011'],
        ['peran' => 'pembeli', 'name' => 'Warung Bu Sari', 'email' => 'sari@jala.test', 'no_hp' => '081200000012'],
        ['peran' => 'pembeli', 'name' => 'Kantin Polibatam', 'email' => 'kantin@jala.test', 'no_hp' => '081200000013'],
        ['peran' => 'pembeli', 'name' => 'Resto Seafood Barelang', 'email' => 'resto@jala.test', 'no_hp' => '081200000014'],
    ];

    public const PENJUAL = [
        'H. Bahar' => ['lokasi' => 'Barelang, Batam', 'rating' => 4.9, 'jumlah_ulasan' => 312, 'jumlah_terjual' => 1240, 'balas_menit' => 15],
        'Pak Samsul' => ['lokasi' => 'Galang, Batam', 'rating' => 4.7, 'jumlah_ulasan' => 61, 'jumlah_terjual' => 190, 'balas_menit' => 30],
        'Pak Darman' => ['lokasi' => 'Sembulang, Batam', 'rating' => 4.9, 'jumlah_ulasan' => 118, 'jumlah_terjual' => 470, 'balas_menit' => 20],
        'Koperasi Tani Makmur' => ['lokasi' => 'Sekupang, Batam', 'rating' => 4.8, 'jumlah_ulasan' => 630, 'jumlah_terjual' => 2450, 'balas_menit' => 10],
    ];

    /** Harga acuan contoh. Beras per kg, produknya dijual per sak 5 kg. */
    public const ACUAN = [
        ['Cabai Rawit', 62000, 'kg'],
        ['Cabai Merah Besar', 51000, 'kg'],
        ['Beras Premium', 14500, 'kg'],
        ['Telur Ayam', 29000, 'kg'],
        ['Ikan Kembung', 42000, 'kg'],
        ['Ikan Tongkol', 37500, 'kg'],
        ['Kakap Merah', 85000, 'kg'],
        ['Paket Sayur', 39000, 'paket'],
        ['Bawang Merah', 38000, 'kg'],
        ['Cabai Merah Keriting', 49000, 'kg'],
        ['Selar Kuning', 36000, 'kg'],
    ];

    /**
     * panen: [selisih hari, jam]. layak: selisih hari.
     * sampai_jumat: masa layak minimal sampai Jumat berikutnya, supaya contoh
     * "untuk hari Jumat" di layar JALA AI selalu bisa dicoba.
     */
    public const PRODUK = [
        ['nama' => 'Ikan Kembung', 'penjual' => 'H. Bahar', 'komoditas' => 'Ikan Kembung', 'kategori' => 'ikan', 'satuan' => 'kg', 'isi_kg' => 1, 'harga' => 38000, 'stok' => 46, 'panen' => [0, '05:40'], 'layak' => 2, 'foto' => 'kembung', 'rating' => 4.9, 'jumlah_ulasan' => 312, 'jumlah_terjual' => 1240, 'catatan' => 'Ukuran sedang, 4 sampai 5 ekor per kilo. Disimpan di es sejak mendarat.'],
        ['nama' => 'Cabai Merah Besar', 'penjual' => 'Koperasi Tani Makmur', 'komoditas' => 'Cabai Merah Besar', 'kategori' => 'sayur', 'satuan' => 'kg', 'isi_kg' => 1, 'harga' => 46500, 'stok' => 84, 'panen' => [-1, '16:00'], 'layak' => 4, 'foto' => 'cabai', 'rating' => 4.8, 'jumlah_ulasan' => 204, 'jumlah_terjual' => 860, 'catatan' => 'Sortiran tangan, tangkai utuh.'],
        ['nama' => 'Beras Premium 5 kg', 'penjual' => 'Koperasi Tani Makmur', 'komoditas' => 'Beras Premium', 'kategori' => 'pokok', 'satuan' => 'sak', 'isi_kg' => 5, 'harga' => 68000, 'stok' => 240, 'panen' => [-2, '10:00'], 'layak' => 90, 'foto' => 'beras', 'rating' => 4.9, 'jumlah_ulasan' => 187, 'jumlah_terjual' => 640, 'catatan' => 'Pulen, kemasan 5 kg.'],
        ['nama' => 'Telur Ayam Negeri', 'penjual' => 'Koperasi Tani Makmur', 'komoditas' => 'Telur Ayam', 'kategori' => 'pokok', 'satuan' => 'kg', 'isi_kg' => 1, 'harga' => 27500, 'stok' => 30, 'panen' => [0, '05:30'], 'layak' => 14, 'foto' => 'telur', 'rating' => 4.7, 'jumlah_ulasan' => 143, 'jumlah_terjual' => 520, 'catatan' => 'Sekitar 16 butir per kilo.'],
        ['nama' => 'Paket Sayur Dapur', 'penjual' => 'Koperasi Tani Makmur', 'komoditas' => 'Paket Sayur', 'kategori' => 'sayur', 'satuan' => 'paket', 'isi_kg' => 1, 'harga' => 35000, 'stok' => 46, 'panen' => [0, '05:00'], 'layak' => 1, 'foto' => 'sayur', 'rating' => 4.8, 'jumlah_ulasan' => 96, 'jumlah_terjual' => 430, 'catatan' => 'Sawi, kangkung, terong, dan kacang panjang.'],
        ['nama' => 'Ikan Tongkol', 'penjual' => 'H. Bahar', 'komoditas' => 'Ikan Tongkol', 'kategori' => 'ikan', 'satuan' => 'kg', 'isi_kg' => 1, 'harga' => 34000, 'stok' => 18, 'panen' => [0, '05:40'], 'layak' => 2, 'foto' => 'tongkol', 'rating' => 4.8, 'jumlah_ulasan' => 155, 'jumlah_terjual' => 980, 'catatan' => 'Utuh, sekitar 8 ons per ekor.'],
        ['nama' => 'Kakap Merah', 'penjual' => 'H. Bahar', 'komoditas' => 'Kakap Merah', 'kategori' => 'ikan', 'satuan' => 'kg', 'isi_kg' => 1, 'harga' => 78000, 'stok' => 12, 'panen' => [0, '05:40'], 'layak' => 2, 'sampai_jumat' => true, 'foto' => 'kakap', 'rating' => 4.9, 'jumlah_ulasan' => 88, 'jumlah_terjual' => 310, 'catatan' => '1 sampai 1,5 kg per ekor, sisik dibersihkan atas permintaan.'],
        ['nama' => 'Kakap Merah', 'penjual' => 'Pak Samsul', 'komoditas' => 'Kakap Merah', 'kategori' => 'ikan', 'satuan' => 'kg', 'isi_kg' => 1, 'harga' => 80000, 'stok' => 14, 'panen' => [0, '04:50'], 'layak' => 2, 'sampai_jumat' => true, 'foto' => 'ikan', 'rating' => 4.7, 'jumlah_ulasan' => 61, 'jumlah_terjual' => 190, 'catatan' => 'Tangkapan Galang, 1 kg per ekor.'],
        ['nama' => 'Cabai Rawit', 'penjual' => 'Pak Darman', 'komoditas' => 'Cabai Rawit', 'kategori' => 'sayur', 'satuan' => 'kg', 'isi_kg' => 1, 'harga' => 56000, 'stok' => 40, 'panen' => [-1, '16:00'], 'layak' => 3, 'sampai_jumat' => true, 'foto' => 'rawit', 'rating' => 4.9, 'jumlah_ulasan' => 118, 'jumlah_terjual' => 470, 'catatan' => 'Rawit merah, dipetik matang.'],
    ];

    /** [produk, penjual, pembeli, jumlah, harga, jumlah pesanan pembeli, rating pembeli] */
    public const PENAWARAN = [
        ['Cabai Rawit', 'Pak Darman', 'Warung Apip', 10, 54000, 3, 4.8],
        ['Cabai Rawit', 'Pak Darman', 'Kantin Polibatam', 25, 47000, 14, 4.9],
        ['Cabai Rawit', 'Pak Darman', 'Resto Seafood Barelang', 30, 50000, 9, 4.7],
        ['Ikan Kembung', 'H. Bahar', 'Warung Bu Sari', 20, 35000, 14, 4.9],
        ['Ikan Kembung', 'H. Bahar', 'Resto Seafood Barelang', 30, 36000, 9, 4.7],
        ['Ikan Kembung', 'H. Bahar', 'Kantin Polibatam', 15, 33000, 8, 4.8],
    ];

    public const KASUS = [
        ['jenis' => 'harga', 'judul' => 'Harga cabai jauh di atas acuan', 'ringkasan' => 'Cabai Merah, Toko Segar Jaya', 'tingkat' => 'tinggi', 'bukti' => [['Akun penjual', 'Umur 2 hari, belum diverifikasi'], ['Harga dipasang', 'Rp122.000, acuan Rp51.000'], ['Riwayat jual', '0 pesanan'], ['Pembeli terdampak', 'Belum ada']], 'ketidakpastian' => 'Penjual bisa saja salah ketik angka. Belum ada transaksi untuk memastikan niatnya.'],
        ['jenis' => 'kedaluwarsa', 'judul' => 'Sayur mendekati kedaluwarsa', 'ringkasan' => 'Paket Sayur, 12 paket tersisa', 'tingkat' => 'sedang', 'bukti' => [['Masa layak', 'Habis besok'], ['Stok tersisa', '12 dari 46 paket'], ['Laju jual', '4 paket per hari'], ['Penjual', 'Bu Lastri, rating 4,8']], 'ketidakpastian' => 'Sisa 8 paket kemungkinan tidak terjual. Penjual belum menurunkan harga.'],
        ['jenis' => 'pengiriman', 'judul' => 'Pesanan tertahan di Diproses', 'ringkasan' => 'Sudah 46 jam tanpa resi', 'tingkat' => 'tinggi', 'bukti' => [['Dibayar', '2 hari lalu, 09.12'], ['Resi', 'Belum diisi'], ['Riwayat penjual', '3 dari 40 pesanan terlambat'], ['Dana', 'Rp412.000 di escrow']], 'ketidakpastian' => 'Data kurir kosong. Barang bisa saja sudah diambil tanpa resi.'],
    ];

    /** Tanggal panen dan masa layak satu produk contoh, dihitung dari waktu sekarang. */
    public static function tanggal(array $produk, ?CarbonImmutable $sekarang = null): array
    {
        $sekarang ??= CarbonImmutable::now();
        $hariIni = $sekarang->startOfDay();
        [$selisih, $jam] = $produk['panen'];

        $panen = $hariIni->addDays($selisih)->setTimeFromTimeString($jam);
        if ($panen->gt($sekarang)) {
            $panen = $panen->subDay();
        }

        $layak = $hariIni->addDays($produk['layak']);
        if ($produk['sampai_jumat'] ?? false) {
            $layak = $layak->max($hariIni->next(CarbonImmutable::FRIDAY));
        }

        return ['panen_pada' => $panen, 'layak_sampai' => $layak];
    }
}

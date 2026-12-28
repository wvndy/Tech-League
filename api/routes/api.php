<?php

use App\Http\Controllers\Api\AdminRingkasanController;
use App\Http\Controllers\Api\AgentRunController;
use App\Http\Controllers\Api\AkunController;
use App\Http\Controllers\Api\AlamatController;
use App\Http\Controllers\Api\ApprovalController;
use App\Http\Controllers\Api\HargaController;
use App\Http\Controllers\Api\KasusController;
use App\Http\Controllers\Api\KatalogController;
use App\Http\Controllers\Api\KeranjangController;
use App\Http\Controllers\Api\LaporanKontenController;
use App\Http\Controllers\Api\ModerasiController;
use App\Http\Controllers\Api\ObrolanController;
use App\Http\Controllers\Api\PemberitahuanController;
use App\Http\Controllers\Api\PenawaranController;
use App\Http\Controllers\Api\PenawaranPenjualController;
use App\Http\Controllers\Api\PengirimanController;
use App\Http\Controllers\Api\PesananController;
use App\Http\Controllers\Api\StatistikController;
use App\Http\Controllers\Api\TindakanController;
use App\Http\Controllers\Api\TokoController;
use App\Http\Controllers\Api\UlasanController;
use Illuminate\Support\Facades\Route;

Route::post('/masuk', [AkunController::class, 'masuk'])->middleware('throttle:60,1');

Route::middleware('throttle:akun')->group(function () {
    Route::post('/daftar', [AkunController::class, 'daftar']);
    Route::post('/otp/verifikasi', [AkunController::class, 'verifikasiOtp']);
    Route::post('/otp/kirim-ulang', [AkunController::class, 'kirimUlangOtp']);
    Route::post('/lupa-sandi', [AkunController::class, 'lupaSandi']);
});

// Dipakai pemuat gambar di aplikasi, yang tidak mengirim token. Alamatnya bertanda tangan dan cepat kedaluwarsa.
Route::get('/kasus/{kasus}/foto', [KasusController::class, 'foto'])->middleware('signed')->name('kasus.foto');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/saya', [AkunController::class, 'saya']);
    Route::post('/keluar', [AkunController::class, 'keluar']);
    Route::get('/pemberitahuan', [PemberitahuanController::class, 'index']);
    Route::post('/pemberitahuan/dibaca', [PemberitahuanController::class, 'dibaca']);

    Route::post('/lapor-konten', [LaporanKontenController::class, 'store'])->middleware('throttle:20,1');

    Route::get('/obrolan', [ObrolanController::class, 'index']);
    Route::post('/obrolan', [ObrolanController::class, 'buka']);
    Route::get('/obrolan/{obrolan}', [ObrolanController::class, 'show']);
    Route::post('/obrolan/{obrolan}/pesan', [ObrolanController::class, 'kirim'])->middleware('throttle:30,1');

    Route::middleware('peran:pembeli')->group(function () {
        Route::get('/produk', [KatalogController::class, 'index']);
        Route::get('/produk/{produk}', [KatalogController::class, 'show']);
        Route::get('/penjual/{penjual}', [KatalogController::class, 'penjual'])->whereNumber('penjual');

        Route::get('/keranjang', [KeranjangController::class, 'index']);
        Route::put('/keranjang/{produk}', [KeranjangController::class, 'atur']);

        Route::get('/harga/riwayat', [HargaController::class, 'riwayat']);
        Route::post('/harga/pengingat', [HargaController::class, 'pengingat']);

        Route::get('/alamat', [AlamatController::class, 'index']);
        Route::post('/alamat', [AlamatController::class, 'store']);
        Route::post('/alamat/{alamat}/utama', [AlamatController::class, 'jadikanUtama']);

        Route::post('/agent/runs', [AgentRunController::class, 'store']);

        Route::get('/checkout', [PesananController::class, 'checkout']);
        Route::get('/pesanan', [PesananController::class, 'index']);
        Route::post('/pesanan', [PesananController::class, 'store']);
        Route::get('/pesanan/{pesanan}', [PesananController::class, 'show']);
        Route::post('/pesanan/{pesanan}/bayar', [PesananController::class, 'bayar']);
        Route::post('/pesanan/{pesanan}/terima', [PesananController::class, 'terima']);
        Route::post('/pesanan/{pesanan}/lapor', [PesananController::class, 'lapor']);
        Route::post('/pesanan/{pesanan}/beli-lagi', [PesananController::class, 'beliLagi']);
        Route::post('/pesanan/{pesanan}/ulasan', [UlasanController::class, 'store']);

        Route::get('/penawaran', [PenawaranController::class, 'index']);
        Route::post('/penawaran', [PenawaranController::class, 'store']);
        Route::post('/penawaran/{penawaran}/batal', [PenawaranController::class, 'batal']);
        Route::post('/penawaran/{penawaran}/terima', [PenawaranController::class, 'terima']);
        Route::post('/penawaran/{penawaran}/tolak', [PenawaranController::class, 'tolak']);
    });

    Route::middleware('peran:petani,nelayan,koperasi')->prefix('penjual')->group(function () {
        Route::get('/beranda', [TokoController::class, 'beranda']);
        Route::get('/produk', [TokoController::class, 'produk']);
        Route::put('/produk/{produk}/stok', [TokoController::class, 'stok']);

        Route::get('/pengiriman', [PengirimanController::class, 'index']);
        Route::get('/pengiriman/{pengiriman}', [PengirimanController::class, 'show']);
        Route::post('/pengiriman/{pengiriman}/kirim', [PengirimanController::class, 'kirim']);
        Route::post('/pengiriman/{pengiriman}/tiba', [PengirimanController::class, 'tiba']);
        Route::put('/ongkir', [TokoController::class, 'ongkir']);
        Route::get('/statistik', StatistikController::class);

        Route::get('/penawaran', [PenawaranPenjualController::class, 'index']);
        Route::post('/penawaran/nilai', [AgentRunController::class, 'nilai']);
        Route::post('/penawaran/{penawaran}/jawab', [PenawaranPenjualController::class, 'jawab']);
        Route::put('/approvals/{approval}/jawaban', [ApprovalController::class, 'ubahJawaban']);

        Route::post('/listing/nilai', [AgentRunController::class, 'listing']);
        Route::put('/approvals/{approval}/listing', [ApprovalController::class, 'ubahListing']);
    });

    Route::middleware('peran:admin')->prefix('admin')->group(function () {
        Route::get('/kasus', [KasusController::class, 'index']);
        Route::get('/kasus/{kasus}', [KasusController::class, 'show']);
        Route::post('/kasus/{kasus}/periksa', [AgentRunController::class, 'kasus']);
        Route::post('/kasus/{kasus}/arahan', [KasusController::class, 'arahan']);
        Route::post('/kasus/{kasus}/putus', [KasusController::class, 'putus']);

        Route::get('/tindakan', [TindakanController::class, 'index']);
        Route::post('/tindakan/jalankan', [TindakanController::class, 'jalankan']);
        Route::get('/audit', [TindakanController::class, 'audit']);
        Route::get('/transaksi', [AdminRingkasanController::class, 'transaksi']);
        Route::get('/harga', [AdminRingkasanController::class, 'harga']);
        Route::post('/harga/perbarui', [AdminRingkasanController::class, 'perbarui'])->middleware('throttle:6,1');
        Route::get('/laporan', [AdminRingkasanController::class, 'laporan']);
        Route::get('/moderasi', [ModerasiController::class, 'index']);
        Route::post('/moderasi', [ModerasiController::class, 'putus']);
    });

    // Pemilik run dan draf diperiksa Policy, apa pun perannya.
    Route::middleware('peran:pembeli,petani,nelayan,koperasi')->group(function () {
        Route::get('/agent/runs/{run}', [AgentRunController::class, 'show']);
        Route::post('/agent/runs/{run}/jawab', [AgentRunController::class, 'jawab']);
        Route::post('/approvals/{approval}/setujui', [ApprovalController::class, 'setujui']);
        Route::post('/approvals/{approval}/tolak', [ApprovalController::class, 'tolak']);
    });
});

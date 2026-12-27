<?php

use App\Http\Controllers\Api\AgentRunController;
use App\Http\Controllers\Api\AkunController;
use App\Http\Controllers\Api\AlamatController;
use App\Http\Controllers\Api\ApprovalController;
use App\Http\Controllers\Api\KatalogController;
use App\Http\Controllers\Api\KeranjangController;
use App\Http\Controllers\Api\PesananController;
use Illuminate\Support\Facades\Route;

Route::post('/masuk', [AkunController::class, 'masuk'])->middleware('throttle:60,1');

Route::middleware('throttle:akun')->group(function () {
    Route::post('/daftar', [AkunController::class, 'daftar']);
    Route::post('/otp/verifikasi', [AkunController::class, 'verifikasiOtp']);
    Route::post('/otp/kirim-ulang', [AkunController::class, 'kirimUlangOtp']);
    Route::post('/lupa-sandi', [AkunController::class, 'lupaSandi']);
});

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/saya', [AkunController::class, 'saya']);
    Route::post('/keluar', [AkunController::class, 'keluar']);

    Route::middleware('peran:pembeli')->group(function () {
        Route::get('/produk', [KatalogController::class, 'index']);
        Route::get('/produk/{produk}', [KatalogController::class, 'show']);
        Route::get('/penjual/{penjual}', [KatalogController::class, 'penjual']);

        Route::get('/keranjang', [KeranjangController::class, 'index']);
        Route::put('/keranjang/{produk}', [KeranjangController::class, 'atur']);

        Route::get('/alamat', [AlamatController::class, 'index']);
        Route::post('/alamat', [AlamatController::class, 'store']);
        Route::post('/alamat/{alamat}/utama', [AlamatController::class, 'jadikanUtama']);

        Route::post('/agent/runs', [AgentRunController::class, 'store']);
        Route::get('/agent/runs/{run}', [AgentRunController::class, 'show']);
        Route::post('/agent/runs/{run}/jawab', [AgentRunController::class, 'jawab']);

        Route::get('/checkout', [PesananController::class, 'checkout']);
        Route::get('/pesanan', [PesananController::class, 'index']);
        Route::post('/pesanan', [PesananController::class, 'store']);
        Route::get('/pesanan/{pesanan}', [PesananController::class, 'show']);
        Route::post('/pesanan/{pesanan}/bayar', [PesananController::class, 'bayar']);
        Route::post('/pesanan/{pesanan}/simulasi-kurir', [PesananController::class, 'simulasiKurir']);
        Route::post('/pesanan/{pesanan}/terima', [PesananController::class, 'terima']);
        Route::post('/pesanan/{pesanan}/beli-lagi', [PesananController::class, 'beliLagi']);

        Route::post('/approvals/{approval}/setujui', [ApprovalController::class, 'setujui']);
        Route::post('/approvals/{approval}/tolak', [ApprovalController::class, 'tolak']);
    });
});

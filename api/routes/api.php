<?php

use App\Http\Controllers\Api\AkunController;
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
});

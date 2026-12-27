<?php

use App\Http\Controllers\AturSandiController;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => ['nama' => 'JALA API']);

Route::get('/atur-sandi/{token}', [AturSandiController::class, 'form'])->name('password.reset');
Route::post('/atur-sandi', [AturSandiController::class, 'simpan'])->middleware('throttle:10,1')->name('sandi.simpan');

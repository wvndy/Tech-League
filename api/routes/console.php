<?php

use Illuminate\Support\Facades\Schedule;

// Setelah jam panen contoh yang paling siang (05.40), supaya tanggalnya tidak di masa depan.
Schedule::command('jala:segarkan-contoh')->dailyAt('06:00');

// Setelah data contoh disegarkan, lalu tiap jam.
Schedule::command('jala:periksa-kasus')->hourlyAt(5);

// Harga acuan asli dari Panel Harga Badan Pangan Nasional.
Schedule::command('jala:ambil-harga-acuan')->twiceDaily(8, 14)->withoutOverlapping();

// Pembeli yang menunggu harga turun.
Schedule::command('jala:kabari-harga')->hourlyAt(20);

// Stok pesanan yang tidak dibayar kembali ke penjual.
Schedule::command('jala:batalkan-pesanan')->everyMinute()->withoutOverlapping();

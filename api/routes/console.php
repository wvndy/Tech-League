<?php

use Illuminate\Support\Facades\Schedule;

// Setelah jam panen contoh yang paling siang (05.40), supaya tanggalnya tidak di masa depan.
Schedule::command('jala:segarkan-contoh')->dailyAt('06:00');

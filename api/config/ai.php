<?php

return [
    'default' => 'gemini',

    // Judul percakapan tidak dipakai, jadi tidak perlu menghabiskan kuota.
    'conversations' => ['generate_title' => false],

    'providers' => [
        'gemini' => [
            'driver' => 'gemini',
            'key' => env('GEMINI_API_KEY'),
            'url' => env('GEMINI_URL', 'https://generativelanguage.googleapis.com/v1beta/'),
        ],
    ],

    'model' => [
        'agen' => env('AI_MODEL_AGEN'),
        'gambar' => env('AI_MODEL_GAMBAR'),
        'suara' => env('AI_MODEL_SUARA'),
        'cadangan' => env('AI_MODEL_CADANGAN'),
    ],

    'batas' => [
        // Per pengguna.
        'run_aktif' => (int) env('AI_MAKS_RUN_AKTIF', 1),
        'run_harian' => (int) env('AI_MAKS_RUN_HARIAN', 20),
        'demo' => [
            'run_aktif' => (int) env('AI_MAKS_RUN_AKTIF_DEMO', 3),
            'run_harian' => (int) env('AI_MAKS_RUN_HARIAN_DEMO', 200),
        ],
        // Per run.
        'panggilan' => (int) env('AI_MAKS_PANGGILAN', 8),
        'detik' => (int) env('AI_MAKS_DETIK', 60),
        // Kuota Gemini per model, untuk semua pengguna.
        'model_per_menit' => (int) env('AI_MODEL_PER_MENIT', 10),
        'model_per_hari' => (int) env('AI_MODEL_PER_HARI', 500),
    ],
];

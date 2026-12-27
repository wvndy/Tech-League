<?php

return [
    'required' => ':Attribute wajib diisi.',
    'string' => ':Attribute harus berupa teks.',
    'email' => 'Format email belum benar.',
    'unique' => ':Attribute sudah terdaftar.',
    'digits' => ':Attribute harus :digits angka.',
    'digits_between' => ':Attribute harus :min sampai :max angka.',
    'enum' => ':Attribute tidak valid.',
    'uuid' => ':Attribute tidak valid.',
    'confirmed' => 'Ulangi :attribute dengan isi yang sama.',
    'min' => ['string' => ':Attribute minimal :min karakter.', 'numeric' => ':Attribute minimal :min.'],
    'max' => ['string' => ':Attribute maksimal :max karakter.', 'numeric' => ':Attribute maksimal :max.'],

    'attributes' => [
        'name' => 'nama lengkap',
        'no_hp' => 'nomor HP',
        'password' => 'kata sandi',
        'login' => 'email atau nomor HP',
        'peran' => 'peran',
        'kode' => 'kode',
    ],
];

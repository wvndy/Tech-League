<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class HargaAcuan extends Model
{
    protected $table = 'harga_acuan';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'harga' => 'integer',
            'tanggal' => 'date',
            'is_contoh' => 'boolean',
        ];
    }
}

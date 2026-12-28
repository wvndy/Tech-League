<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PesanObrolan extends Model
{
    protected $table = 'pesan_obrolan';

    protected $guarded = [];

    protected function casts(): array
    {
        return ['dibaca_pada' => 'datetime', 'disembunyikan_pada' => 'datetime'];
    }

    public function obrolan(): BelongsTo
    {
        return $this->belongsTo(Obrolan::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}

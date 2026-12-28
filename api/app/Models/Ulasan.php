<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Ulasan extends Model
{
    protected $table = 'ulasan';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'bintang' => 'integer',
            'disembunyikan_pada' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class);
    }

    public function pesananItem(): BelongsTo
    {
        return $this->belongsTo(PesananItem::class);
    }
}

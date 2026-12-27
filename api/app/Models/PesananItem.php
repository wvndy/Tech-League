<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PesananItem extends Model
{
    protected $table = 'pesanan_item';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'jumlah' => 'float',
            'harga' => 'integer',
            'harga_acuan' => 'integer',
            'subtotal' => 'integer',
        ];
    }

    public function pesanan(): BelongsTo
    {
        return $this->belongsTo(Pesanan::class);
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class);
    }

    public function penjual(): BelongsTo
    {
        return $this->belongsTo(Penjual::class);
    }
}

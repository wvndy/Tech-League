<?php

namespace App\Models;

use App\Enums\StatusPenawaran;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Penawaran extends Model
{
    protected $table = 'penawaran';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'status' => StatusPenawaran::class,
            'jumlah' => 'float',
            'harga' => 'integer',
            'harga_balik' => 'integer',
            'pembeli_rating' => 'float',
            'dijawab_pada' => 'datetime',
            'is_contoh' => 'boolean',
        ];
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class);
    }

    public function pembeli(): BelongsTo
    {
        return $this->belongsTo(User::class, 'pembeli_id');
    }

    public function approval(): BelongsTo
    {
        return $this->belongsTo(Approval::class);
    }
}

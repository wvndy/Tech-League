<?php

namespace App\Models;

use App\Enums\StatusKasus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Kasus extends Model
{
    protected $table = 'kasus';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'status' => StatusKasus::class,
            'bukti' => 'array',
            'is_contoh' => 'boolean',
        ];
    }

    public function pelapor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'pelapor_id');
    }

    public function pesanan(): BelongsTo
    {
        return $this->belongsTo(Pesanan::class);
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class);
    }
}

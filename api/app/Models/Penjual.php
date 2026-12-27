<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Penjual extends Model
{
    protected $table = 'penjual';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'rating' => 'float',
            'is_contoh' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function produk(): HasMany
    {
        return $this->hasMany(Produk::class);
    }
}

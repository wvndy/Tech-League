<?php

namespace App\Models;

use App\Enums\StatusPengiriman;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Pengiriman extends Model
{
    protected $table = 'pengiriman';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'status' => StatusPengiriman::class,
            'dikirim_pada' => 'datetime',
            'tiba_pada' => 'datetime',
        ];
    }

    /** Bagian milik toko pengguna ini, dari pesanan yang sudah dibayar. */
    public function scopeUntukToko(Builder $query, User $user): void
    {
        $query->whereRelation('penjual', 'user_id', $user->id)->whereHas('pesanan', fn ($q) => $q->whereNotNull('dibayar_pada'));
    }

    public function pesanan(): BelongsTo
    {
        return $this->belongsTo(Pesanan::class);
    }

    public function penjual(): BelongsTo
    {
        return $this->belongsTo(Penjual::class);
    }
}

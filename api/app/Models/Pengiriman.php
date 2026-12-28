<?php

namespace App\Models;

use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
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

    /** Masih harus diantar atau sedang di jalan. Pesanan yang dananya sudah dikembalikan tidak ikut. */
    public function scopeBelumSampai(Builder $query): void
    {
        $query->whereIn('status', [StatusPengiriman::Menunggu, StatusPengiriman::Dikirim])
            ->whereHas('pesanan', fn ($q) => $q->whereIn('status', [StatusPesanan::Dibayar, StatusPesanan::Diproses, StatusPesanan::Dikirim]));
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

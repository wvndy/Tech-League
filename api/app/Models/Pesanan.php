<?php

namespace App\Models;

use App\Enums\StatusPesanan;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Pesanan extends Model
{
    protected $table = 'pesanan';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'status' => StatusPesanan::class,
            'kirim_mulai' => 'datetime',
            'kirim_selesai' => 'datetime',
            'subtotal' => 'integer',
            'ongkir' => 'integer',
            'biaya_layanan' => 'integer',
            'total' => 'integer',
            'total_acuan' => 'integer',
            'bayar_sebelum' => 'datetime',
            'dibayar_pada' => 'datetime',
            'selesai_pada' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function approval(): BelongsTo
    {
        return $this->belongsTo(Approval::class);
    }

    public function item(): HasMany
    {
        return $this->hasMany(PesananItem::class);
    }

    public function pengiriman(): HasMany
    {
        return $this->hasMany(Pengiriman::class);
    }
}

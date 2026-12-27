<?php

namespace App\Models;

use App\Enums\StatusPenawaran;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class KeranjangItem extends Model
{
    protected $table = 'keranjang_item';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'jumlah' => 'float',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function penawaran(): BelongsTo
    {
        return $this->belongsTo(Penawaran::class);
    }

    /** Kesepakatan yang masih berlaku untuk barang ini. Selain itu, harga normal yang dipakai. */
    public function kesepakatan(): ?Penawaran
    {
        $p = $this->penawaran_id ? $this->penawaran : null;
        $berlaku = $p
            && $p->status === StatusPenawaran::Sepakat
            && $p->pesanan_id === null
            && ! $p->kedaluwarsa()
            && $p->pembeli_id === $this->user_id
            && $p->produk_id === $this->produk_id
            && $p->jumlah === $this->jumlah;

        return $berlaku ? $p : null;
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class);
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Produk extends Model
{
    protected $table = 'produk';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'isi_kg' => 'float',
            'harga' => 'integer',
            'stok' => 'float',
            'panen_pada' => 'datetime',
            'layak_sampai' => 'date',
            'rating' => 'float',
            'aktif' => 'boolean',
            'is_contoh' => 'boolean',
        ];
    }

    public function penjual(): BelongsTo
    {
        return $this->belongsTo(Penjual::class);
    }

    /** Hanya produk aktif, berstok, dan masih layak hari ini. */
    public function scopeTersedia(Builder $query): void
    {
        $query->where('aktif', true)->where('stok', '>', 0)->whereDate('layak_sampai', '>=', today());
    }

    /** Harga acuan terbaru, dihitung per satuan jual produk ini. */
    public function hargaAcuan(): ?int
    {
        $acuan = HargaAcuan::where('komoditas', $this->komoditas)->orderByDesc('tanggal')->first();

        if (! $acuan) {
            return null;
        }

        // Beras dijual per sak, sedangkan acuannya per kg.
        return $acuan->satuan === 'kg' ? (int) round($acuan->harga * $this->isi_kg) : $acuan->harga;
    }
}

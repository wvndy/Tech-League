<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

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

    public function penawaran(): HasMany
    {
        return $this->hasMany(Penawaran::class);
    }

    /** Hanya produk aktif, berstok, dan masih layak hari ini. */
    public function scopeTersedia(Builder $query): void
    {
        $query->where('aktif', true)->where('stok', '>', 0)->whereDate('layak_sampai', '>=', today());
    }

    /** Harga acuan terbaru untuk komoditas ini. */
    public function acuan(): HasOne
    {
        // Harga asli selalu didahulukan. Baris contoh hanya dipakai jika komoditas itu belum punya harga asli.
        return $this->hasOne(HargaAcuan::class, 'komoditas', 'komoditas')->ofMany(['is_contoh' => 'min', 'tanggal' => 'max']);
    }

    /** Harga acuan terbaru, dihitung per satuan jual produk ini. */
    public function hargaAcuan(): ?int
    {
        $acuan = $this->loadMissing('acuan')->acuan;

        if (! $acuan) {
            return null;
        }

        // Beras dijual per sak, sedangkan acuannya per kg.
        return $acuan->satuan === 'kg' ? (int) round($acuan->harga * $this->isi_kg) : $acuan->harga;
    }

    /** Aturan yang sama dengan scopeTersedia, untuk satu produk. */
    public function bisaDibeli(): bool
    {
        return $this->aktif && $this->stok > 0 && $this->layak_sampai->gte(today());
    }

    /** Contoh: "Mendarat 05.40", "Panen kemarin", "Disiapkan 25 Des". */
    public function labelPanen(): string
    {
        $kata = ['ikan' => 'Mendarat', 'sayur' => 'Panen'][$this->kategori] ?? 'Disiapkan';

        return $kata.' '.match (true) {
            $this->panen_pada->isToday() => $this->panen_pada->format('H.i'),
            $this->panen_pada->isYesterday() => 'kemarin',
            default => $this->panen_pada->translatedFormat('j M'),
        };
    }
}

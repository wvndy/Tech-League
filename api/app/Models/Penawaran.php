<?php

namespace App\Models;

use App\Enums\StatusPenawaran;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Penawaran extends Model
{
    /** Tawar balik dan harga sepakat berlaku selama ini sejak dijawab. */
    public const BERLAKU_JAM = 48;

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

    /** Sudah dijanjikan ke pembeli, belum dipesan, dan belum kedaluwarsa. */
    public function scopeMengikat(Builder $query): void
    {
        $query->whereIn('status', [StatusPenawaran::Balik, StatusPenawaran::Sepakat])
            ->whereNull('pesanan_id')
            ->where('dijawab_pada', '>', now()->subHours(self::BERLAKU_JAM));
    }

    public function kedaluwarsa(): bool
    {
        return in_array($this->status, [StatusPenawaran::Balik, StatusPenawaran::Sepakat], true)
            && $this->pesanan_id === null
            && $this->dijawab_pada->lte(now()->subHours(self::BERLAKU_JAM));
    }

    public function hargaSepakat(): int
    {
        return $this->harga_balik ?? $this->harga;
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

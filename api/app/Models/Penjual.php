<?php

namespace App\Models;

use App\Enums\StatusPesanan;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasManyThrough;

class Penjual extends Model
{
    protected $table = 'penjual';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'is_contoh' => 'boolean',
        ];
    }

    /** @var ?array{0: ?float, 1: int} */
    private ?array $nilai = null;

    /** Sama seperti produk: angkanya dari ulasan dan pesanan yang selesai, bukan kolom lama. */
    public function getRatingAttribute(): ?float
    {
        return $this->nilai()[0];
    }

    public function getJumlahUlasanAttribute(): int
    {
        return $this->nilai()[1];
    }

    public function getJumlahTerjualAttribute(): int
    {
        return PesananItem::where('penjual_id', $this->id)->whereRelation('pesanan', 'status', StatusPesanan::Selesai)->distinct()->count('pesanan_id');
    }

    /** @return array{0: ?float, 1: int} */
    private function nilai(): array
    {
        if ($this->nilai === null) {
            $n = $this->ulasan()->selectRaw('avg(bintang) as rata, count(*) as banyak')->toBase()->first();
            $this->nilai = [$n->rata === null ? null : round((float) $n->rata, 1), (int) $n->banyak];
        }

        return $this->nilai;
    }

    public function ulasan(): HasManyThrough
    {
        return $this->hasManyThrough(Ulasan::class, Produk::class)->whereNull('ulasan.disembunyikan_pada');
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

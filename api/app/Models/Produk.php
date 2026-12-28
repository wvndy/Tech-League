<?php

namespace App\Models;

use App\Enums\StatusPesanan;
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
            'aktif' => 'boolean',
            'is_contoh' => 'boolean',
        ];
    }

    /**
     * Rating, jumlah ulasan, dan jumlah terjual dihitung dari ulasan dan pesanan sungguhan,
     * jadi angka contoh di kolom lama tidak pernah tampil.
     */
    public function getRatingAttribute(): ?float
    {
        return $this->penilaian ? round((float) $this->penilaian->rata, 1) : null;
    }

    public function getJumlahUlasanAttribute(): int
    {
        return (int) ($this->penilaian->banyak ?? 0);
    }

    public function getJumlahTerjualAttribute(): float
    {
        if (! array_key_exists('jumlah_selesai', $this->attributes)) {
            $this->loadSum('terjual as jumlah_selesai', 'jumlah');
        }

        return (float) $this->attributes['jumlah_selesai'];
    }

    /** Rata-rata dan jumlah ulasan, dimuat sekaligus untuk banyak produk. */
    public function penilaian(): HasOne
    {
        return $this->hasOne(Ulasan::class)->whereNull('disembunyikan_pada')
            ->selectRaw('produk_id, avg(bintang) as rata, count(*) as banyak')->groupBy('produk_id');
    }

    public function terjual(): HasMany
    {
        return $this->hasMany(PesananItem::class)->whereRelation('pesanan', 'status', StatusPesanan::Selesai);
    }

    public function ulasan(): HasMany
    {
        return $this->hasMany(Ulasan::class)->whereNull('disembunyikan_pada');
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

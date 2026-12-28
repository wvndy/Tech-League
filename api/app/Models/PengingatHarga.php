<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PengingatHarga extends Model
{
    protected $table = 'pengingat_harga';

    protected $guarded = [];

    protected function casts(): array
    {
        return ['harga_saat' => 'integer'];
    }

    /** Harga per kg termurah yang sedang dijual di JALA. */
    public static function termurah(string $komoditas): ?int
    {
        return Produk::tersedia()->where('komoditas', $komoditas)->get(['harga', 'isi_kg'])
            ->map(fn (Produk $p) => (int) round($p->harga / ($p->isi_kg ?: 1)))->min();
    }
}

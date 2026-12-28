<?php

namespace App\Models;

use App\Enums\Peran;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Obrolan extends Model
{
    protected $table = 'obrolan';

    protected $guarded = [];

    public function pengguna(): BelongsTo
    {
        return $this->belongsTo(User::class, 'pengguna_id');
    }

    public function lawan(): BelongsTo
    {
        return $this->belongsTo(User::class, 'lawan_id');
    }

    public function pesan(): HasMany
    {
        return $this->hasMany(PesanObrolan::class);
    }

    /** Nama yang dilihat lawan bicaranya. */
    public static function nama(User $user): string
    {
        return match (true) {
            $user->peran === Peran::Admin => 'Admin JALA',
            $user->peran->penjual() => $user->penjual?->nama ?? $user->name,
            default => $user->name,
        };
    }
}

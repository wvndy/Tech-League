<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AuditLog extends Model
{
    const UPDATED_AT = null;

    protected $guarded = [];

    protected function casts(): array
    {
        return ['data' => 'array'];
    }

    public static function catat(?User $user, string $aksi, string $keterangan, ?Model $subjek = null, array $data = []): self
    {
        return self::create([
            'user_id' => $user?->id,
            'pelaku' => $user ? $user->peran->value : 'sistem',
            'aksi' => $aksi,
            'keterangan' => $keterangan,
            'subjek_tipe' => $subjek?->getTable(),
            'subjek_id' => $subjek?->getKey(),
            'data' => $data ?: null,
        ]);
    }
}

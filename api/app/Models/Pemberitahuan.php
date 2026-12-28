<?php

namespace App\Models;

use App\Enums\Peran;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

class Pemberitahuan extends Model
{
    protected $table = 'pemberitahuan';

    protected $guarded = [];

    protected function casts(): array
    {
        return ['dibaca_pada' => 'datetime'];
    }

    public static function untuk(int $userId, string $judul, string $isi, string $ikon = 'bell', ?string $tujuan = null, ?int $kasusId = null): void
    {
        self::create([
            'user_id' => $userId,
            'kasus_id' => $kasusId,
            'judul' => Str::limit($judul, 200),
            'isi' => Str::limit($isi, 490),
            'ikon' => $ikon,
            'tujuan' => $tujuan,
        ]);
    }

    public static function untukAdmin(string $judul, string $isi, string $ikon = 'alert', ?string $tujuan = null): void
    {
        foreach (User::where('peran', Peran::Admin)->pluck('id') as $id) {
            self::untuk($id, $judul, $isi, $ikon, $tujuan);
        }
    }
}

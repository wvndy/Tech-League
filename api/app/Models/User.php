<?php

namespace App\Models;

use App\Enums\Peran;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

// 'peran' sengaja tidak fillable, supaya tidak bisa diubah dari input pengguna.
#[Fillable(['name', 'email', 'no_hp', 'password'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    protected function casts(): array
    {
        return [
            'hp_terverifikasi_pada' => 'datetime',
            'password' => 'hashed',
            'peran' => Peran::class,
            'is_demo' => 'boolean',
        ];
    }

    public function penjual(): HasOne
    {
        return $this->hasOne(Penjual::class);
    }

    public function alamat(): HasMany
    {
        return $this->hasMany(Alamat::class);
    }

    public function pesanan(): HasMany
    {
        return $this->hasMany(Pesanan::class);
    }

    public function agentRuns(): HasMany
    {
        return $this->hasMany(AgentRun::class);
    }

    /** Ubah +62 812-3456 menjadi 08123456 supaya satu nomor punya satu bentuk. */
    public static function rapikanHp(string $hp): string
    {
        return preg_replace('/^(62|(?=8))/', '0', preg_replace('/\D/', '', $hp));
    }
}

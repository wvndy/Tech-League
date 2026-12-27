<?php

namespace App\Enums;

enum Peran: string
{
    case Pembeli = 'pembeli';
    case Petani = 'petani';
    case Nelayan = 'nelayan';
    case Koperasi = 'koperasi';
    case Admin = 'admin';

    /** Peran yang punya toko dan boleh berjualan. */
    public function penjual(): bool
    {
        return in_array($this, [self::Petani, self::Nelayan, self::Koperasi], true);
    }

    /** Admin tidak bisa mendaftar sendiri. */
    public static function bolehDaftar(): array
    {
        return array_values(array_filter(self::cases(), fn (self $p) => $p !== self::Admin));
    }
}

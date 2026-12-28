<?php

namespace App\Enums;

/** Cara antar. Sekarang penjual yang mengantar. Kode lainnya tersisa pada pesanan lama. */
enum Kurir: string
{
    case Penjual = 'penjual';
    case Dingin = 'dingin';
    case Kargo = 'kargo';
    case Reguler = 'reguler';

    public function label(): string
    {
        return match ($this) {
            self::Penjual => 'Diantar penjual',
            self::Dingin => 'Kurir pendingin JALA',
            self::Kargo => 'Kargo pendingin gabungan',
            self::Reguler => 'Kurir reguler',
        };
    }

    public function keterangan(): string
    {
        return 'Tiap penjual mengantar pesanannya sendiri';
    }
}

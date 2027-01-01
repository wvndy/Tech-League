<?php

namespace App\Enums;

/** Semua metode adalah simulasi. Tidak ada uang yang berpindah. */
enum MetodeBayar: string
{
    case Dana = 'dana';
    case VaBri = 'va_bri';
    case VaBca = 'va_bca';
    case Qris = 'qris';

    public function label(): string
    {
        return match ($this) {
            self::Dana => 'DANA',
            self::VaBri => 'Virtual Account BRI',
            self::VaBca => 'Virtual Account BCA',
            self::Qris => 'QRIS',
        };
    }

    public function keterangan(): string
    {
        return match ($this) {
            self::Dana => 'Dompet digital',
            self::VaBri => 'Bayar dari ATM atau BRImo',
            self::VaBca => 'Bayar dari ATM atau m-BCA',
            self::Qris => 'Semua e-wallet dan m-banking',
        };
    }
}

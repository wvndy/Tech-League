<?php

namespace App\Enums;

/** Semua metode adalah simulasi. Tidak ada uang yang berpindah. */
enum MetodeBayar: string
{
    case Dana = 'dana';
    case Ovo = 'ovo';
    case VaBri = 'va_bri';
    case VaBca = 'va_bca';
    case Qris = 'qris';

    public function label(): string
    {
        return match ($this) {
            self::Dana => 'DANA',
            self::Ovo => 'OVO',
            self::VaBri => 'Virtual Account BRI',
            self::VaBca => 'Virtual Account BCA',
            self::Qris => 'QRIS',
        };
    }

    public function keterangan(): string
    {
        return match ($this) {
            self::Dana => 'Dompet digital',
            self::Ovo => 'Belum terhubung, untuk mencoba pembayaran gagal',
            self::VaBri => 'Bayar dari ATM atau BRImo',
            self::VaBca => 'Bayar dari ATM atau m-BCA',
            self::Qris => 'Semua e-wallet dan m-banking',
        };
    }

    /** OVO sengaja selalu gagal, sama seperti di rancangan. */
    public function terhubung(): bool
    {
        return $this !== self::Ovo;
    }
}

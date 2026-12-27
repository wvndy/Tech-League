<?php

namespace App\Enums;

enum StatusPesanan: string
{
    case MenungguPembayaran = 'menunggu_pembayaran';
    case Dibayar = 'dibayar';
    case Diproses = 'diproses';
    case Dikirim = 'dikirim';
    case Tiba = 'tiba';
    case Selesai = 'selesai';
    case Dibatalkan = 'dibatalkan';

    public function label(): string
    {
        return match ($this) {
            self::MenungguPembayaran => 'Belum dibayar',
            self::Dibayar => 'Dibayar',
            self::Diproses => 'Diproses',
            self::Dikirim => 'Dikirim',
            self::Tiba => 'Tiba',
            self::Selesai => 'Selesai',
            self::Dibatalkan => 'Dibatalkan',
        };
    }

    /** Pesanan yang sudah ditutup. */
    public static function tutup(): array
    {
        return [self::Selesai, self::Dibatalkan];
    }
}

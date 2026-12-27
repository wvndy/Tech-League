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
    case Dikembalikan = 'dikembalikan';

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
            self::Dikembalikan => 'Dana kembali',
        };
    }

    /** Pesanan yang sudah ditutup. */
    public static function tutup(): array
    {
        return [self::Selesai, self::Dibatalkan, self::Dikembalikan];
    }

    /** Sudah dibayar, dananya masih ditahan. */
    public static function ditahan(): array
    {
        return [self::Dibayar, self::Diproses, self::Dikirim, self::Tiba];
    }
}

<?php

namespace App\Enums;

/** Kurir simulasi. Ongkosnya dari docs/jala-ui/sumber/data.js. */
enum Kurir: string
{
    case Dingin = 'dingin';
    case Kargo = 'kargo';
    case Reguler = 'reguler';

    private const KARGO_MIN_KG = 20;

    public function label(): string
    {
        return match ($this) {
            self::Dingin => 'Kurir pendingin JALA',
            self::Kargo => 'Kargo pendingin gabungan',
            self::Reguler => 'Kurir reguler',
        };
    }

    public function keterangan(): string
    {
        return match ($this) {
            self::Dingin => 'Diantar terpisah per penjual',
            self::Kargo => 'Satu kedatangan, minimal '.self::KARGO_MIN_KG.' kg',
            self::Reguler => 'Tanpa pendingin, per penjual',
        };
    }

    public function ongkir(int $penjual): int
    {
        return match ($this) {
            self::Dingin => 12000 * $penjual,
            self::Kargo => 35000,
            self::Reguler => 8000 * $penjual,
        };
    }

    /** Alasan kurir ini tidak bisa dipakai, atau null jika bisa. */
    public function masalah(bool $perluDingin, float $kg): ?string
    {
        return match (true) {
            $this === self::Reguler && $perluDingin => 'Ikan dan sayur wajib memakai pendingin.',
            $this === self::Kargo && $kg < self::KARGO_MIN_KG => 'Kargo gabungan minimal '.self::KARGO_MIN_KG.' kg.',
            default => null,
        };
    }
}

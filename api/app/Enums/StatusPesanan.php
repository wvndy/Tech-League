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
}

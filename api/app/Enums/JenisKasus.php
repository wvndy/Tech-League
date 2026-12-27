<?php

namespace App\Enums;

enum JenisKasus: string
{
    case Harga = 'harga';
    case Kedaluwarsa = 'kedaluwarsa';
    case Pengiriman = 'pengiriman';
    case Sengketa = 'sengketa';
}

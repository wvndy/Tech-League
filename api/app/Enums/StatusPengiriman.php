<?php

namespace App\Enums;

enum StatusPengiriman: string
{
    case Menunggu = 'menunggu';
    case Dikirim = 'dikirim';
    case Tiba = 'tiba';
}

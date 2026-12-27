<?php

namespace App\Enums;

enum StatusLangkah: string
{
    case Berjalan = 'berjalan';
    case Selesai = 'selesai';
    case Perhatian = 'perhatian';
    case Gagal = 'gagal';
}

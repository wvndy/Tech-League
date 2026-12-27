<?php

namespace App\Enums;

enum StatusPenawaran: string
{
    case Menunggu = 'menunggu';
    case Balik = 'balik';
    case Sepakat = 'sepakat';
    case Tolak = 'tolak';
    case Batal = 'batal';
}

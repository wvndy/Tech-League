<?php

namespace App\Enums;

enum StatusKasus: string
{
    case Baru = 'baru';
    case Diproses = 'diproses';
    case Selesai = 'selesai';
}

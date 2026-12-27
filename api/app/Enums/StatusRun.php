<?php

namespace App\Enums;

enum StatusRun: string
{
    case Berjalan = 'berjalan';
    case ButuhJawaban = 'butuh_jawaban';
    case MenungguPersetujuan = 'menunggu_persetujuan';
    case Disetujui = 'disetujui';
    case Ditolak = 'ditolak';
    case Gagal = 'gagal';
}

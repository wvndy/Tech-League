<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Models\Pesanan;
use Illuminate\Http\JsonResponse;

/** Transaksi, harga acuan, dan laporan bulanan untuk admin. Semuanya dibaca dari isi database. */
class AdminRingkasanController extends Controller
{
    /** Sudah dibayar tetapi belum diantar selama ini dianggap tertahan. */
    private const TERTAHAN_JAM = 24;

    public function transaksi(): JsonResponse
    {
        $jumlah = fn ($q) => (int) $q->sum('total');
        $terbaru = Pesanan::whereNotNull('dibayar_pada')->with(['user:id,name', 'laporan'])->latest('dibayar_pada')->limit(30)->get();

        return response()->json([
            'ditahan' => $jumlah(Pesanan::whereIn('status', StatusPesanan::ditahan())),
            'menunggu' => Pesanan::where('status', StatusPesanan::Tiba)->count(),
            'cair_minggu' => $jumlah(Pesanan::where('status', StatusPesanan::Selesai)->where('selesai_pada', '>=', now()->startOfWeek())),
            'dikembalikan' => $jumlah(Pesanan::where('status', StatusPesanan::Dikembalikan)),
            'terbaru' => $terbaru->map(function (Pesanan $p) {
                $tertahan = in_array($p->status, [StatusPesanan::Dibayar, StatusPesanan::Diproses], true)
                    && $p->dibayar_pada->lte(now()->subHours(self::TERTAHAN_JAM));

                return [
                    'id' => $p->id,
                    'kode' => $p->kode,
                    'keterangan' => $tertahan
                        ? (int) $p->dibayar_pada->diffInHours(now()).' jam belum diantar'
                        : $p->user->name.', '.($p->dibayar_pada->isToday() ? 'hari ini' : $p->dibayar_pada->translatedFormat('j M')),
                    'total' => $p->total,
                    'status' => match (true) {
                        $p->status === StatusPesanan::Dikembalikan => 'Dikembalikan',
                        $p->status === StatusPesanan::Selesai => 'Cair',
                        $p->laporan !== null => 'Sengketa',
                        $tertahan => 'Tertahan',
                        default => 'Ditahan',
                    },
                    'kasus_id' => $p->laporan?->id,
                ];
            }),
        ]);
    }
}

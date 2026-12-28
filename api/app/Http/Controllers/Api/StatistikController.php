<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Models\Pesanan;
use App\Models\PesananItem;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;

/** Angka penjualan satu toko, hanya dari pesanan yang benar-benar selesai. */
class StatistikController extends Controller
{
    /** Jam paling ramai baru disebut kalau pesanannya cukup. */
    private const MIN_PESANAN_JAM = 5;

    public function __invoke(Request $request): JsonResponse
    {
        $penjual = $request->user()->penjual()->firstOrFail();
        $kini = CarbonImmutable::now();
        $awal = $kini->startOfMonth();
        $item = self::selesai($awal->subMonth())->where('penjual_id', $penjual->id)->get();
        $bulanIni = $item->filter(fn (PesananItem $i) => $i->pesanan->selesai_pada->gte($awal));

        return response()->json([
            'bulan' => $kini->translatedFormat('F'),
            'bulan_lalu' => $awal->subMonth()->translatedFormat('F'),
            'total' => (int) $bulanIni->sum('subtotal'),
            'lalu' => (int) $item->filter(fn (PesananItem $i) => $i->pesanan->selesai_pada->lt($awal))->sum('subtotal'),
            'harian' => collect(range(6, 0))->map(fn (int $n) => $kini->subDays($n))->map(fn (CarbonImmutable $h) => [
                'label' => $h->translatedFormat('D'),
                'nilai' => (int) $item->filter(fn (PesananItem $i) => $i->pesanan->selesai_pada->isSameDay($h))->sum('subtotal'),
            ]),
            'kg' => round($bulanIni->where('satuan', 'kg')->sum('jumlah'), 2),
            'pesanan' => $bulanIni->unique('pesanan_id')->count(),
            'rating' => $penjual->rating,
            'di_bawah_acuan' => self::diBawahAcuan($bulanIni),
            'ramai' => $this->jamRamai($penjual->id),
        ]);
    }

    /** Barang dari pesanan yang selesai sejak [sejak]. */
    public static function selesai(CarbonImmutable $sejak)
    {
        return PesananItem::with('pesanan')->whereHas('pesanan', fn ($q) => $q->where('status', StatusPesanan::Selesai)->where('selesai_pada', '>=', $sejak));
    }

    /** Rata-rata persen di bawah harga acuan. Kosong kalau belum ada penjualan. */
    public static function diBawahAcuan(Collection $item): ?float
    {
        $persen = $item->filter(fn (PesananItem $i) => $i->harga_acuan > 0)->map(fn (PesananItem $i) => ($i->harga_acuan - $i->harga) * 100 / $i->harga_acuan);

        return $persen->isEmpty() ? null : round($persen->average(), 1);
    }

    private function jamRamai(int $penjualId): ?string
    {
        $jam = Pesanan::whereNotNull('dibayar_pada')->whereHas('item', fn ($q) => $q->where('penjual_id', $penjualId))->pluck('dibayar_pada');
        if ($jam->count() < self::MIN_PESANAN_JAM) {
            return null;
        }
        // Jendela 3 jam dengan pembayaran terbanyak.
        $per = $jam->countBy(fn ($w) => intdiv(CarbonImmutable::parse($w)->hour, 3) * 3)->sortDesc();
        $mulai = $per->keys()->first();

        return sprintf('%02d.00 sampai %02d.00', $mulai, $mulai + 3);
    }
}

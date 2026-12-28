<?php

namespace App\Http\Controllers\Api;

use App\Enums\JenisKasus;
use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Models\HargaAcuan;
use App\Models\Kasus;
use App\Models\Pesanan;
use App\Models\PesananItem;
use App\Models\Produk;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Str;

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

    public function harga(): JsonResponse
    {
        $terbaru = HargaAcuan::where('is_contoh', false)->orderByDesc('tanggal')->get()->unique('komoditas')->sortBy('komoditas')->values();

        return response()->json([
            'sumber' => 'Panel Harga Badan Pangan Nasional',
            'tanggal' => $terbaru->max('tanggal')?->translatedFormat('j M Y'),
            'data' => $terbaru->map(fn (HargaAcuan $h) => [
                'komoditas' => $h->komoditas,
                'harga' => $h->harga,
                'satuan' => $h->satuan,
                'tanggal' => $h->tanggal->translatedFormat('j M'),
                // Kepulauan Riau, atau rata-rata nasional kalau daerah tidak melapor hari itu.
                'wilayah' => Str::afterLast($h->sumber, ', '),
            ]),
        ]);
    }

    public function perbarui(): JsonResponse
    {
        // 424, bukan 5xx, supaya aplikasi menampilkan pesannya.
        abort_unless(Artisan::call('jala:ambil-harga-acuan') === 0, 424, 'Panel Harga tidak bisa dihubungi. Harga lama tetap dipakai.');

        return $this->harga();
    }

    public function laporan(): JsonResponse
    {
        $kini = CarbonImmutable::now();
        $awal = $kini->startOfMonth();
        $selesai = fn (CarbonImmutable $bulan) => (int) Pesanan::where('status', StatusPesanan::Selesai)
            ->whereBetween('selesai_pada', [$bulan, $bulan->endOfMonth()])->sum('total');
        $item = StatistikController::selesai($awal)->get();
        $dibayar = Pesanan::where('dibayar_pada', '>=', $awal)->count();
        $sengketa = Kasus::where('jenis', JenisKasus::Sengketa)->whereHas('pesanan', fn ($q) => $q->where('dibayar_pada', '>=', $awal))->count();

        $data = [
            'bulan' => $kini->translatedFormat('F'),
            'bulan_lalu' => $awal->subMonth()->translatedFormat('F'),
            'total' => $selesai($awal),
            'lalu' => $selesai($awal->subMonth()),
            'bulanan' => collect(range(4, 0))->map(fn (int $n) => $awal->subMonths($n))->map(fn (CarbonImmutable $b) => [
                'label' => $b->translatedFormat('M'),
                'nilai' => $selesai($b),
            ]),
            'penjual_aktif' => Produk::where('aktif', true)->distinct()->count('penjual_id'),
            'dihemat' => (int) $item->sum(fn (PesananItem $i) => max(0, $i->harga_acuan - $i->harga) * $i->jumlah),
            'di_bawah_acuan' => StatistikController::diBawahAcuan($item),
            'sengketa' => $dibayar === 0 ? null : round($sengketa * 100 / $dibayar, 1),
        ];

        // Dipakai tombol salin di aplikasi, bisa ditempel ke spreadsheet.
        $data['csv'] = implode("\n", [
            "Laporan,{$data['bulan']} {$kini->year}",
            "Nilai pesanan selesai,{$data['total']}",
            "Bulan lalu,{$data['lalu']}",
            "Penjual aktif,{$data['penjual_aktif']}",
            "Dihemat pembeli,{$data['dihemat']}",
            'Rata-rata di bawah acuan (%),'.($data['di_bawah_acuan'] ?? ''),
            'Pesanan bersengketa (%),'.($data['sengketa'] ?? ''),
        ]);

        return response()->json($data);
    }
}

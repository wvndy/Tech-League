<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\HargaAcuan;
use App\Models\PengingatHarga;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Str;

/** Riwayat harga acuan asli dan pengingat saat harga di JALA turun. Baris contoh tidak pernah ikut. */
class HargaController extends Controller
{
    private const HARI = 14;

    public function riwayat(Request $request): JsonResponse
    {
        $data = $request->validate(['komoditas' => ['nullable', 'string', 'max:60']]);
        $pilihan = HargaAcuan::where('is_contoh', false)->distinct()->orderBy('komoditas')->pluck('komoditas');
        $komoditas = $data['komoditas'] ?? $pilihan->first();

        $riwayat = HargaAcuan::where('is_contoh', false)->where('komoditas', $komoditas)
            ->whereDate('tanggal', '>=', today()->subDays(self::HARI - 1))->orderBy('tanggal')->get();
        $terbaru = HargaAcuan::where('is_contoh', false)->where('komoditas', $komoditas)->latest('tanggal')->first();

        return response()->json([
            'pilihan' => $pilihan,
            'komoditas' => $komoditas,
            'harga' => $komoditas === null ? null : PengingatHarga::termurah($komoditas),
            'acuan' => $terbaru?->harga,
            'sumber' => $this->sumber($riwayat->pluck('sumber'), $terbaru?->sumber),
            'riwayat' => $riwayat->map(fn (HargaAcuan $h) => ['tanggal' => $h->tanggal->translatedFormat('j M'), 'harga' => $h->harga]),
            'diingatkan' => PengingatHarga::where('user_id', $request->user()->id)->where('komoditas', $komoditas)->exists(),
        ]);
    }

    /** Grafik bisa memuat hari dari Kepri dan hari dari rata-rata nasional. Semuanya disebut. */
    private function sumber(Collection $dipakai, ?string $terbaru): ?string
    {
        $wilayah = $dipakai->map(fn (string $s) => Str::afterLast($s, ', '))->unique();

        return $wilayah->count() < 2 ? $terbaru : Str::beforeLast($terbaru, ', ').', '.$wilayah->implode(' dan ');
    }

    public function pengingat(Request $request): JsonResponse
    {
        $data = $request->validate(['komoditas' => ['required', 'string', 'max:60'], 'nyala' => ['required', 'boolean']]);
        $milik = ['user_id' => $request->user()->id, 'komoditas' => $data['komoditas']];

        if (! $data['nyala']) {
            PengingatHarga::where($milik)->delete();
        } else {
            $harga = PengingatHarga::termurah($data['komoditas']);
            abort_if($harga === null, 409, 'Belum ada yang menjual barang ini, jadi belum bisa diingatkan.');
            PengingatHarga::updateOrCreate($milik, ['harga_saat' => $harga]);
        }

        return response()->json(['diingatkan' => (bool) $data['nyala']]);
    }
}

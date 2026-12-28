<?php

namespace App\Http\Controllers\Api;

use App\Enums\Peran;
use App\Http\Controllers\Controller;
use App\Models\LaporanKonten;
use App\Models\Pemberitahuan;
use App\Models\PesanObrolan;
use App\Models\Produk;
use App\Models\Ulasan;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class LaporanKontenController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $saya = $request->user();
        abort_if($saya->peran === Peran::Admin, 403, 'Admin memutuskan laporan, tidak membuatnya.');
        $data = $request->validate([
            'jenis' => ['required', Rule::in(array_keys(LaporanKonten::ALASAN))],
            'id' => ['required', 'integer'],
            'alasan' => ['required', 'string'],
        ]);
        abort_unless(in_array($data['alasan'], LaporanKonten::ALASAN[$data['jenis']], true), 422, 'Pilih alasan dari daftar.');
        abort_unless($this->bisaDilihat($saya, $data['jenis'], $data['id']), 404);

        // Satu laporan menunggu per orang per konten.
        $laporan = LaporanKonten::firstOrCreate(
            ['pelapor_id' => $saya->id, 'jenis' => $data['jenis'], 'konten_id' => $data['id'], 'status' => 'menunggu'],
            ['alasan' => $data['alasan']],
        );
        if ($laporan->wasRecentlyCreated) {
            Pemberitahuan::untukAdmin('Konten dilaporkan', $data['alasan'].'.', 'shield', '/admin/moderasi');
        }

        return response()->json(['pesan' => 'Laporan terkirim ke admin.'], 201);
    }

    private function bisaDilihat(User $saya, string $jenis, int $id): bool
    {
        return match ($jenis) {
            'produk' => Produk::whereKey($id)->where('aktif', true)->exists(),
            'ulasan' => Ulasan::whereKey($id)->whereNull('disembunyikan_pada')->exists(),
            // Hanya pesan lawan bicara di obrolan sendiri.
            'chat' => PesanObrolan::whereKey($id)->where('user_id', '!=', $saya->id)
                ->whereHas('obrolan', fn ($q) => $q->where('pengguna_id', $saya->id)->orWhere('lawan_id', $saya->id))->exists(),
        };
    }
}

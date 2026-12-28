<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pemberitahuan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Kabar untuk satu akun. Setiap orang hanya melihat miliknya. */
class PemberitahuanController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $milik = Pemberitahuan::where('user_id', $request->user()->id);

        return response()->json([
            'baru' => (clone $milik)->whereNull('dibaca_pada')->count(),
            'data' => $milik->latest('id')->limit(50)->get()->map(fn (Pemberitahuan $p) => [
                'id' => $p->id,
                'ikon' => $p->ikon,
                'judul' => $p->judul,
                'isi' => $p->isi,
                'waktu' => $p->created_at->isToday() ? $p->created_at->format('H.i') : $p->created_at->translatedFormat('j M'),
                'baru' => $p->dibaca_pada === null,
                'tujuan' => $p->tujuan,
            ]),
        ]);
    }

    /** Tanpa id berarti semuanya ditandai dibaca. */
    public function dibaca(Request $request): JsonResponse
    {
        $data = $request->validate(['id' => ['nullable', 'integer']]);

        Pemberitahuan::where('user_id', $request->user()->id)
            ->whereNull('dibaca_pada')
            ->when($data['id'] ?? null, fn ($q, $id) => $q->whereKey($id))
            ->update(['dibaca_pada' => now()]);

        return $this->index($request);
    }
}

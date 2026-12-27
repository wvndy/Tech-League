<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPenawaran;
use App\Exceptions\RencanaDitolak;
use App\Http\Controllers\Controller;
use App\Http\Resources\ProdukResource;
use App\Models\Penawaran;
use App\Models\Produk;
use App\Models\User;
use App\Support\JawabanPenawaran;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

/** Penawaran dari sisi penjual. */
class PenawaranPenjualController extends Controller
{
    public const ATURAN_JAWABAN = [
        'keputusan' => ['required', 'in:terima,balik,tolak'],
        'harga_balik' => ['nullable', 'required_if:keputusan,balik', 'integer'],
    ];

    public function index(Request $request): JsonResponse
    {
        return $this->daftar($request->user());
    }

    /** Penjual menjawab satu penawaran sendiri, tanpa agen. */
    public function jawab(Request $request, Penawaran $penawaran): JsonResponse
    {
        Gate::authorize('jawab', $penawaran);
        $jawaban = $request->validate(self::ATURAN_JAWABAN);

        DB::transaction(function () use ($request, $penawaran, $jawaban) {
            $produk = Produk::lockForUpdate()->findOrFail($penawaran->produk_id);
            try {
                JawabanPenawaran::kirim(JawabanPenawaran::susun($produk, [['penawaran_id' => $penawaran->id, ...$jawaban]]), $request->user());
            } catch (RencanaDitolak $e) {
                abort(409, $e->getMessage());
            }
        });

        return $this->daftar($request->user());
    }

    /** Dikelompokkan per produk, karena stoknya dibagi di antara penawaran itu. */
    private function daftar(User $user): JsonResponse
    {
        $produk = Produk::whereRelation('penjual', 'user_id', $user->id)
            ->whereHas('penawaran', $this->tampil(...))
            ->with([...ProdukResource::RELASI, 'penawaran' => fn ($q) => $this->tampil($q)->with('pembeli:id,name')->orderBy('id')])
            ->orderBy('id')->get()
            ->sortByDesc(fn (Produk $p) => $p->penawaran->contains('status', StatusPenawaran::Menunggu))->values();

        return response()->json(['data' => $produk->map(fn (Produk $p) => [
            'produk' => new ProdukResource($p),
            'stok_bebas' => JawabanPenawaran::stokBebas($p),
            'diminta' => $p->penawaran->where('status', StatusPenawaran::Menunggu)->sum('jumlah'),
            'daftar' => $p->penawaran->map(fn (Penawaran $o) => [
                'id' => $o->id,
                'pembeli' => $o->pembeli->name,
                'jumlah' => $o->jumlah,
                'harga' => $o->harga,
                'harga_balik' => $o->harga_balik,
                'kali_belanja' => $o->pembeli_jumlah_pesanan,
                'rating' => $o->pembeli_rating,
                'status' => $o->kedaluwarsa() ? 'kedaluwarsa' : $o->status->value,
            ]),
        ])]);
    }

    /** Yang menunggu, ditambah yang dijawab dalam dua hari terakhir. */
    private function tampil($query)
    {
        return $query->where('status', '!=', StatusPenawaran::Batal)
            ->where(fn ($q) => $q->where('status', StatusPenawaran::Menunggu)->orWhere('dijawab_pada', '>', now()->subHours(Penawaran::BERLAKU_JAM)));
    }
}

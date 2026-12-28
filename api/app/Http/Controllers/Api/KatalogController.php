<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProdukResource;
use App\Models\Penjual;
use App\Models\Produk;
use App\Models\Ulasan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class KatalogController extends Controller
{
    private const MAKS = 60;

    public function index(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate([
            'cari' => ['nullable', 'string', 'max:60'],
            'kategori' => ['nullable', Rule::in(['ikan', 'sayur', 'pokok'])],
            'rating_min' => ['nullable', 'numeric', 'between:0,5'],
            'urut' => ['nullable', Rule::in(['hemat', 'murah', 'laris', 'baru'])],
        ]);

        $produk = Produk::tersedia()
            ->with(ProdukResource::RELASI)
            ->when($data['kategori'] ?? null, fn ($q, $kategori) => $q->where('kategori', $kategori))
            ->when($data['cari'] ?? null, function ($q, $cari) {
                // % dan _ dari pengguna dicari apa adanya, bukan sebagai pola.
                $pola = '%'.addcslashes($cari, '%_\\').'%';
                $q->where(fn ($q) => $q->where('nama', 'like', $pola)->orWhereRelation('penjual', 'nama', 'like', $pola));
            })
            ->orderBy('id')
            ->get()
            // Rating dihitung saat diambil, jadi disaring setelahnya.
            ->when($data['rating_min'] ?? null, fn ($c, $min) => $c->filter(fn (Produk $p) => $p->rating >= $min));

        if (($data['urut'] ?? null) === 'laris') {
            $produk->loadSum('terjual as jumlah_selesai', 'jumlah');
        }

        $produk = match ($data['urut'] ?? 'hemat') {
            'murah' => $produk->sortBy('harga'),
            'laris' => $produk->sortByDesc('jumlah_terjual'),
            'baru' => $produk->sortByDesc('panen_pada'),
            // Tanpa harga acuan tidak bisa disebut hemat, jadi ditaruh di akhir.
            'hemat' => $produk->sortBy(fn (Produk $p) => $p->hargaAcuan() ? $p->harga / $p->hargaAcuan() : INF),
        };

        return ProdukResource::collection($produk->take(self::MAKS)->values());
    }

    public function show(Produk $produk): ProdukResource
    {
        return new ProdukResource($produk->load(ProdukResource::RELASI));
    }

    public function penjual(Penjual $penjual): JsonResponse
    {
        $produk = $penjual->produk()->tersedia()->with(ProdukResource::RELASI)->orderBy('id')->limit(self::MAKS)->get();

        return response()->json([
            'penjual' => [
                'id' => $penjual->id,
                'nama' => $penjual->nama,
                'peran' => $penjual->user->peran->value,
                'lokasi' => $penjual->lokasi,
                'rating' => $penjual->rating,
                'jumlah_ulasan' => $penjual->jumlah_ulasan,
                'jumlah_terjual' => $penjual->jumlah_terjual,
            ],
            'produk' => ProdukResource::collection($produk),
            'ulasan' => Ulasan::whereNull('disembunyikan_pada')->whereRelation('produk', 'penjual_id', $penjual->id)
                ->with(['user:id,name', 'produk:id,nama'])->latest('id')->limit(10)->get()
                ->map(fn (Ulasan $u) => [
                    'id' => $u->id,
                    'nama' => $u->user->name,
                    'produk' => $u->produk->nama,
                    'bintang' => $u->bintang,
                    'label' => $u->label,
                    'isi' => $u->isi,
                ]),
        ]);
    }
}

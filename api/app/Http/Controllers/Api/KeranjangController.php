<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPenawaran;
use App\Http\Controllers\Controller;
use App\Http\Resources\ProdukResource;
use App\Models\KeranjangItem;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class KeranjangController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        return $this->isi($request->user());
    }

    /** Jumlah dikirim utuh, bukan selisih, supaya permintaan yang terulang tidak menggandakan barang. */
    public function atur(Request $request, Produk $produk): JsonResponse
    {
        $jumlah = (float) $request->validate(['jumlah' => ['required', 'numeric', 'decimal:0,2', 'between:0,99999']])['jumlah'];
        $kunci = ['user_id' => $request->user()->id, 'produk_id' => $produk->id];

        if ($jumlah <= 0) {
            // Membuang barang harga sepakat berarti membatalkannya, supaya stok penjual tidak tertahan.
            $lama = KeranjangItem::where($kunci)->with('penawaran')->first();
            $lama?->kesepakatan()?->update(['status' => StatusPenawaran::Batal]);
            $lama?->delete();

            return $this->isi($request->user());
        }

        $lama = KeranjangItem::where($kunci)->with('penawaran')->first();
        if ($lama?->kesepakatan() && $lama->jumlah !== $jumlah) {
            throw ValidationException::withMessages(['jumlah' => 'Jumlah harga sepakat tidak bisa diubah. Hapus dulu untuk memakai harga normal.']);
        }

        if ($masalah = $this->masalah($produk, $jumlah)) {
            throw ValidationException::withMessages(['jumlah' => $masalah]);
        }

        KeranjangItem::updateOrCreate($kunci, ['jumlah' => $jumlah]);

        return $this->isi($request->user());
    }

    /** Semua harga dan total dihitung dari database, tidak pernah dari HP. */
    private function isi(User $user): JsonResponse
    {
        $relasi = array_map(fn ($r) => "produk.{$r}", ProdukResource::RELASI);
        $baris = KeranjangItem::where('user_id', $user->id)->with([...$relasi, 'penawaran'])->orderBy('id')->get()->map(function (KeranjangItem $item) {
            $sepakat = $item->kesepakatan()?->hargaSepakat();
            $harga = $sepakat ?? $item->produk->harga;

            return [
                'produk' => new ProdukResource($item->produk),
                'jumlah' => $item->jumlah,
                'harga_sepakat' => $sepakat,
                'subtotal' => (int) round($harga * $item->jumlah),
                'hemat' => (int) round((($item->produk->hargaAcuan() ?? $harga) - $harga) * $item->jumlah),
                'masalah' => $this->masalah($item->produk, $item->jumlah),
            ];
        });

        // Barang yang stoknya sudah tidak cukup tetap tampil, tetapi tidak ikut dijumlahkan.
        $bisaDibeli = $baris->whereNull('masalah');

        return response()->json([
            'item' => $baris,
            'subtotal' => $bisaDibeli->sum('subtotal'),
            'hemat' => $bisaDibeli->sum('hemat'),
        ]);
    }

    private function masalah(Produk $produk, float $jumlah): ?string
    {
        return match (true) {
            ! $produk->bisaDibeli() => 'Barang ini sudah tidak tersedia.',
            $jumlah > $produk->stok => 'Stok tinggal '.str_replace('.', ',', (string) $produk->stok)." {$produk->satuan}.",
            default => null,
        };
    }
}

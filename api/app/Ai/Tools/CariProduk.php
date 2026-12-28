<?php

namespace App\Ai\Tools;

use App\Models\Produk;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

class CariProduk extends ToolJala
{
    private const HASIL = 8;

    public function description(): string
    {
        return 'Cari satu jenis barang di katalog JALA. Hasilnya paling banyak 8 produk. Stok dan masa layak diperiksa dengan tool lain.';
    }

    public function schema(JsonSchema $schema): array
    {
        return ['kata_kunci' => $schema->string()->description('Nama barang, misalnya "kakap" atau "cabai rawit".')->required()];
    }

    public function handle(Request $request): string
    {
        $kunci = $request->validate(['kata_kunci' => ['required', 'string', 'max:60']])['kata_kunci'];
        $kata = array_values(array_unique(array_filter(
            preg_split('/[^\pL\pN]+/u', mb_strtolower($kunci)),
            fn ($k) => mb_strlen($k) >= 3,
        )));

        $cocok = fn (Produk $p) => count(array_filter($kata, fn ($k) => str_contains(mb_strtolower("{$p->nama} {$p->komoditas} {$p->kategori}"), $k)));
        $produk = $kata ? Produk::tersedia()->with(['acuan', 'penjual'])
            ->where(function ($q) use ($kata) {
                foreach ($kata as $k) {
                    $q->orWhere('nama', 'like', "%{$k}%")->orWhere('komoditas', 'like', "%{$k}%")->orWhere('kategori', 'like', "%{$k}%");
                }
            })
            ->limit(100)->get() : collect();

        // "Cabai rawit" cocok dua kata, jadi "Cabai Merah" yang cocok satu kata tidak ikut.
        $terbaik = $produk->max($cocok);
        $produk = $produk->filter(fn (Produk $p) => $cocok($p) === $terbaik)->sortBy('harga')->take(self::HASIL)->values();
        $this->temukan($produk->pluck('id')->all());

        $nama = $this->teks($kunci);
        $this->perhatian = $produk->isEmpty();
        $this->ringkasan = $produk->isEmpty()
            ? "{$nama}: tidak ada di katalog"
            : "{$nama}: {$produk->count()} produk dari {$produk->pluck('penjual_id')->unique()->count()} penjual";

        return $this->hasil(['produk' => $produk->map(fn (Produk $p) => [
            'produk_id' => $p->id,
            'nama' => $this->teks($p->nama),
            'penjual' => $this->teks($p->penjual->nama),
            'harga' => $p->harga,
            'satuan' => $p->satuan,
            'isi_kg' => $p->isi_kg,
        ])]);
    }
}

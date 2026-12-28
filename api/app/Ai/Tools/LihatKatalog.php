<?php

namespace App\Ai\Tools;

use App\Models\Produk;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Illuminate\Validation\Rule;
use Laravel\Ai\Tools\Request;

/** Semua barang yang sedang dijual dalam satu panggilan, supaya model tidak menebak jenisnya satu per satu. */
class LihatKatalog extends ToolJala
{
    private const KATEGORI = ['semua', 'ikan', 'sayur', 'pokok'];

    public function description(): string
    {
        return 'Lihat semua barang yang sedang dijual di JALA, lengkap dengan harga, stok, dan masa layak.';
    }

    public function schema(JsonSchema $schema): array
    {
        return ['kategori' => $schema->string()->enum(self::KATEGORI)->description('Pakai "semua" jika pengguna tidak menyebut jenisnya.')->required()];
    }

    public function handle(Request $request): string
    {
        $kategori = $request->validate(['kategori' => ['required', Rule::in(self::KATEGORI)]])['kategori'];
        $produk = Produk::tersedia()->with(['acuan', 'penjual'])
            ->when($kategori !== 'semua', fn ($q) => $q->where('kategori', $kategori))
            ->orderBy('kategori')->orderBy('nama')->orderBy('harga')->get();
        $tampil = $produk->take(self::MAKS);
        $this->temukan($tampil->pluck('id')->all());

        $this->perhatian = $produk->isEmpty();
        $this->ringkasan = $produk->isEmpty()
            ? 'Belum ada barang yang dijual'
            : "{$produk->count()} barang dari {$produk->pluck('penjual_id')->unique()->count()} penjual";

        return $this->hasil([
            'produk' => $tampil->map(fn (Produk $p) => [
                'produk_id' => $p->id,
                'nama' => $this->teks($p->nama),
                'penjual' => $this->teks($p->penjual->nama),
                'harga' => $p->harga,
                'satuan' => $p->satuan,
                'stok' => $p->stok,
                'layak_sampai' => $p->layak_sampai->toDateString(),
                'harga_acuan' => $p->hargaAcuan(),
            ])->values(),
            'belum_ditampilkan' => $produk->count() - $tampil->count(),
        ]);
    }
}

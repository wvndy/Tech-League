<?php

namespace App\Ai\Tools;

use App\Support\BuktiKasus;
use App\Support\RencanaPesanan;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

class BacaKasus extends ToolJala
{
    public function description(): string
    {
        return 'Baca isi kasus dan buktinya dari database.';
    }

    public function schema(JsonSchema $schema): array
    {
        return [];
    }

    public function handle(Request $request): string
    {
        $kasus = $this->run->kasus;
        $bukti = BuktiKasus::untuk($kasus);
        $this->ringkasan = $this->teks($kasus->judul).', '.count($bukti).' bukti';

        return $this->hasil([
            'jenis' => $kasus->jenis->value,
            'judul' => $this->teks($kasus->judul, 100),
            'produk_id' => $kasus->produk_id,
            'barang' => $kasus->pesanan?->item->map(fn ($i) => $this->teks($i->nama).' '.RencanaPesanan::angka($i->jumlah)." {$i->satuan}"),
            // Nama pembeli dan alamat tidak ikut dikirim.
            'bukti' => array_map(fn ($b) => ['hal' => $b[0], 'isi' => $this->teks($b[1], 500)], $bukti),
        ]);
    }
}

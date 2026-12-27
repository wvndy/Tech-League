<?php

namespace App\Ai\Tools;

use App\Models\HargaAcuan;
use App\Support\RencanaListing;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

/** Mencocokkan nama barang dengan komoditas yang punya harga acuan. */
class CariKomoditas extends ToolJala
{
    public function description(): string
    {
        return 'Cocokkan nama barang dengan komoditas yang bisa dijual di JALA. Hasilnya berisi harga acuan, pilihan satuan, dan pilihan penyimpanan.';
    }

    public function schema(JsonSchema $schema): array
    {
        return ['nama' => $schema->string()->description('Nama barang, misalnya "selar kuning".')->required()];
    }

    public function handle(Request $request): string
    {
        $nama = $request->validate(['nama' => ['required', 'string', 'max:60']])['nama'];
        $kata = array_filter(preg_split('/[^\pL\pN]+/u', mb_strtolower($nama)), fn ($k) => mb_strlen($k) >= 3 && $k !== 'ikan');
        $semua = RencanaListing::komoditas();
        $nilai = fn (HargaAcuan $h) => count(array_filter($kata, fn ($k) => str_contains(mb_strtolower($h->komoditas), $k)));
        $terbaik = $semua->max($nilai);
        $cocok = $terbaik ? $semua->filter(fn ($h) => $nilai($h) === $terbaik)->values() : collect();

        if ($cocok->isEmpty()) {
            $this->ringkasan = "{$this->teks($nama)}: belum bisa dijual di JALA";
            $this->perhatian = true;

            return $this->hasil(['komoditas' => [], 'yang_bisa_dijual' => $semua->pluck('komoditas')->all()]);
        }

        $this->ringkasan = $cocok->map(fn ($h) => "{$h->komoditas}, acuan Rp".number_format($h->harga, 0, ',', '.').'/kg')->implode('. ')
            .($cocok->contains('is_contoh', true) ? ' (data contoh)' : '');

        return $this->hasil([
            'komoditas' => $cocok->map(fn (HargaAcuan $h) => [
                'nama' => $h->komoditas,
                'harga_acuan_per_kg' => $h->harga,
                'pilihan_penyimpanan' => collect(RencanaListing::PENYIMPANAN[RencanaListing::kategori($h->komoditas)])->map(fn ($hari, $cara) => "{$cara}, layak {$hari} hari")->values(),
            ]),
            'pilihan_satuan' => array_column(RencanaListing::SATUAN, 'label'),
        ]);
    }
}

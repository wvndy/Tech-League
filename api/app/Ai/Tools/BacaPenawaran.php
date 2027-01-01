<?php

namespace App\Ai\Tools;

use App\Models\Penawaran;
use App\Support\JawabanPenawaran;
use App\Support\RencanaPesanan;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

/** Nama pembeli sengaja tidak dikirim ke model. Nomor penawaran sudah cukup untuk menilai. */
class BacaPenawaran extends ToolJala
{
    public function description(): string
    {
        return 'Baca semua penawaran yang menunggu jawaban untuk produk ini.';
    }

    public function schema(JsonSchema $schema): array
    {
        return ['produk_id' => $schema->integer()->required()];
    }

    public function handle(Request $request): string
    {
        $id = $request->validate(['produk_id' => ['required', 'integer']])['produk_id'];
        $produk = $this->cari([$id])->with('acuan')->first();
        if (! $produk) {
            return $this->tidakAda();
        }

        $daftar = JawabanPenawaran::menunggu($produk);
        $minta = $daftar->sum('jumlah');
        $bebas = JawabanPenawaran::stokBebas($produk);
        $acuan = $produk->hargaAcuan();
        $this->perhatian = $minta > $bebas;
        $this->ringkasan = "{$daftar->count()} penawaran, ".RencanaPesanan::angka($minta)." {$produk->satuan}";

        return $this->hasil([
            'produk_id' => $produk->id,
            'satuan' => $produk->satuan,
            'harga_jual' => $produk->harga,
            'stok_bebas' => $bebas,
            'total_diminta' => $minta,
            'stok_cukup_untuk_semua' => $minta <= $bebas,
            // Dihitung server, supaya agen tidak menebak kombinasi yang muat.
            ...$minta > $bebas ? ['kebagian_stok_menurut_prioritas' => JawabanPenawaran::kebagianStok($produk)] : [],
            'penawaran' => $daftar->map(fn (Penawaran $p) => [
                'penawaran_id' => $p->id,
                'jumlah' => $p->jumlah,
                'harga' => $p->harga,
                'selisih_harga_jual_persen' => (int) round(($p->harga / $produk->harga - 1) * 100),
                'selisih_acuan_persen' => $acuan ? (int) round(($p->harga / $acuan - 1) * 100) : null,
                'kali_belanja' => $p->pembeli_jumlah_pesanan,
                'rating_pembeli' => $p->pembeli_rating,
            ])->all(),
        ]);
    }
}

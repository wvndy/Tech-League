<?php

namespace App\Ai\Tools;

use App\Models\Produk;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

class CekMasaLayak extends ToolJala
{
    public function description(): string
    {
        return 'Periksa apakah produk masih layak pada tanggal kirim.';
    }

    public function schema(JsonSchema $schema): array
    {
        return [
            ...$this->skemaProduk($schema),
            'tanggal_kirim' => $schema->string()->description('Format YYYY-MM-DD.')->required(),
        ];
    }

    public function handle(Request $request): string
    {
        $tanggal = $request->validate(['tanggal_kirim' => ['required', 'date_format:Y-m-d']])['tanggal_kirim'];
        $produk = $this->produk($request);
        if ($produk->isEmpty()) {
            return $this->tidakAda();
        }

        $layak = fn (Produk $p) => $p->layak_sampai->toDateString() >= $tanggal;
        $this->perhatian = ! $produk->every($layak);
        $this->ringkasan = $produk
            ->map(fn (Produk $p) => "{$this->teks($p->nama)} layak sampai {$p->layak_sampai->translatedFormat('l j M')}")
            ->unique()->implode(', ');

        return $this->hasil(['masa_layak' => $produk->map(fn (Produk $p) => [
            'produk_id' => $p->id,
            'layak_sampai' => $p->layak_sampai->toDateString(),
            'layak_saat_kirim' => $layak($p),
        ])]);
    }
}

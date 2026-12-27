<?php

namespace App\Ai\Tools;

use App\Models\Produk;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

class HargaAcuanBapanas extends ToolJala
{
    public function description(): string
    {
        return 'Bandingkan harga produk dengan harga acuan terbaru di database JALA.';
    }

    public function schema(JsonSchema $schema): array
    {
        return $this->skemaProduk($schema);
    }

    public function handle(Request $request): string
    {
        $produk = $this->produk($request);
        if ($produk->isEmpty()) {
            return $this->tidakAda();
        }

        $selisih = fn (Produk $p) => $p->hargaAcuan() ? (int) round(($p->harga / $p->hargaAcuan() - 1) * 100) : null;
        $diAtas = $produk->filter(fn (Produk $p) => $p->hargaAcuan() !== null && $p->harga > $p->hargaAcuan());
        $tanpa = $produk->filter(fn (Produk $p) => $p->hargaAcuan() === null);
        $sebut = fn ($daftar) => $daftar->map(fn (Produk $p) => $this->teks($p->nama))->unique()->implode(', ');

        $this->perhatian = $diAtas->isNotEmpty() || $tanpa->isNotEmpty();
        $this->ringkasan = implode('. ', array_filter([
            $diAtas->isNotEmpty() ? "{$sebut($diAtas)} di atas acuan" : null,
            $tanpa->isNotEmpty() ? "{$sebut($tanpa)} belum punya acuan" : null,
        ])) ?: ($produk->count() === 1 ? "{$sebut($produk)} tidak melebihi acuan" : 'Semua tidak melebihi acuan');
        if ($produk->contains(fn (Produk $p) => $p->acuan?->is_contoh)) {
            $this->ringkasan .= ' (data contoh)';
        }

        return $this->hasil(['harga' => $produk->map(fn (Produk $p) => [
            'produk_id' => $p->id,
            'harga' => $p->harga,
            'harga_acuan' => $p->hargaAcuan(),
            'selisih_persen' => $selisih($p),
            'sumber' => $p->acuan?->sumber,
        ])]);
    }
}

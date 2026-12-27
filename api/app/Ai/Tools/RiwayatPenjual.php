<?php

namespace App\Ai\Tools;

use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

class RiwayatPenjual extends ToolJala
{
    public function description(): string
    {
        return 'Lihat rating dan riwayat jual penjual dari produk. Pakai hanya jika perlu memilih di antara beberapa penjual.';
    }

    public function schema(JsonSchema $schema): array
    {
        return $this->skemaProduk($schema);
    }

    public function handle(Request $request): string
    {
        $penjual = $this->produk($request)->pluck('penjual')->unique('id')->values();
        if ($penjual->isEmpty()) {
            return $this->tidakAda();
        }

        $this->ringkasan = $penjual
            ->map(fn ($p) => $this->teks($p->nama).($p->rating ? ' rating '.number_format($p->rating, 1, ',') : ' belum ada rating'))
            ->implode(', ');

        return $this->hasil(['penjual' => $penjual->map(fn ($p) => [
            'nama' => $this->teks($p->nama),
            'rating' => $p->rating,
            'jumlah_ulasan' => $p->jumlah_ulasan,
            'jumlah_terjual' => $p->jumlah_terjual,
        ])]);
    }
}

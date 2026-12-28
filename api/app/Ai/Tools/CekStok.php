<?php

namespace App\Ai\Tools;

use App\Models\Produk;
use App\Support\RencanaPesanan;
use Closure;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Illuminate\Support\Collection;
use Laravel\Ai\Tools\Request;

class CekStok extends ToolJala
{
    public function description(): string
    {
        return 'Periksa stok terkini. Isi jumlah dengan kebutuhan penuh pengguna untuk barang itu, bukan jumlah yang sudah dibagi.';
    }

    public function schema(JsonSchema $schema): array
    {
        return ['item' => $schema->array()->items($schema->object([
            'produk_id' => $schema->integer()->required(),
            'jumlah' => $schema->number()->description('Jumlah yang dibutuhkan, dalam satuan jual produk.')->required(),
        ]))->description('Semua barang yang perlu dicek.')->required()];
    }

    public function handle(Request $request): string
    {
        $butuh = collect($request->validate([
            'item' => ['required', 'array', 'min:1', 'max:'.self::MAKS],
            'item.*.produk_id' => ['required', 'integer'],
            'item.*.jumlah' => ['required', 'numeric', 'gt:0', 'max:99999'],
        ])['item'])->pluck('jumlah', 'produk_id');

        $produk = $this->cari($butuh->keys()->all())->with('penjual')->orderBy('id')->get();
        if ($produk->isEmpty()) {
            return $this->tidakAda();
        }

        $stok = fn (Produk $p) => $p->bisaDibeli() ? $p->stok : 0.0;
        $this->perhatian = $produk->contains(fn (Produk $p) => $stok($p) < $butuh[$p->id]);
        $this->ringkasan = $produk->map(fn (Produk $p) => "{$this->teks($p->nama)} {$this->teks($p->penjual->nama)} ".RencanaPesanan::angka($stok($p))." {$p->satuan}")->implode(', ');

        return $this->hasil(['stok' => $produk->map(fn (Produk $p) => [
            'produk_id' => $p->id,
            'stok' => $stok($p),
            'satuan' => $p->satuan,
            'cukup' => $stok($p) >= $butuh[$p->id],
        ]), 'gabungan_penjual' => $this->gabungan($produk, $butuh, $stok)]);
    }

    /** Barang yang tidak cukup dari satu penjual. Jumlah stoknya dihitung di sini, bukan oleh model. */
    private function gabungan(Collection $produk, Collection $butuh, Closure $stok): Collection
    {
        return $produk->groupBy(fn (Produk $p) => "{$p->komoditas}|{$p->satuan}")
            ->filter(fn (Collection $g) => $g->pluck('penjual_id')->unique()->count() > 1 && $g->every(fn (Produk $p) => $stok($p) < $butuh[$p->id]))
            ->map(fn (Collection $g) => [
                'produk_id' => $g->pluck('id')->all(),
                'cukup_jika_digabung' => $g->sum($stok) >= $g->max(fn (Produk $p) => $butuh[$p->id]),
                'terbanyak_dari_satu_penjual' => $g->max($stok),
                'terbanyak_jika_digabung' => min($g->sum($stok), $g->max(fn (Produk $p) => $butuh[$p->id])),
            ])->values();
    }
}

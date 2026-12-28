<?php

namespace App\Http\Resources;

use App\Models\Produk;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Produk */
class ProdukResource extends JsonResource
{
    /** Relasi yang harus dimuat lebih dulu. */
    public const RELASI = ['acuan', 'penjual.user', 'penilaian'];

    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'nama' => $this->nama,
            'kategori' => $this->kategori,
            'komoditas' => $this->komoditas,
            'satuan' => $this->satuan,
            'harga' => $this->harga,
            'stok' => $this->stok,
            'tersedia' => $this->bisaDibeli(),
            'panen' => $this->labelPanen(),
            'layak_sampai' => $this->layak_sampai->translatedFormat('l j M'),
            'sisa_hari' => (int) today()->diffInDays($this->layak_sampai),
            // Mengikuti alamat yang dipakai HP, jadi tidak bergantung pada APP_URL.
            'foto' => $this->foto ? url($this->foto) : null,
            'catatan' => $this->catatan,
            'rating' => $this->rating,
            'jumlah_ulasan' => $this->jumlah_ulasan,
            // Harga selalu dikirim bersama acuannya, lengkap dengan sumber dan tanggal.
            'acuan' => $this->acuan ? [
                'harga' => $this->hargaAcuan(),
                'sumber' => $this->acuan->sumber,
                'tanggal' => $this->acuan->tanggal->translatedFormat('j M Y'),
                'is_contoh' => $this->acuan->is_contoh,
            ] : null,
            'penjual' => [
                'id' => $this->penjual->id,
                'nama' => $this->penjual->nama,
                'peran' => $this->penjual->user->peran->value,
                'lokasi' => $this->penjual->lokasi,
            ],
        ];
    }
}

<?php

namespace App\Http\Resources;

use App\Models\Pengiriman;
use App\Support\RencanaPesanan;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Yang dilihat penjual: nama pembeli, alamat antar, dan barangnya sendiri.
 * Tanpa nomor HP, email, dan barang penjual lain.
 *
 * @mixin Pengiriman
 */
class PengirimanResource extends JsonResource
{
    /** Relasi yang harus dimuat lebih dulu. */
    public const RELASI = ['pesanan.user:id,name', 'pesanan.item.produk'];

    public function toArray(Request $request): array
    {
        $item = $this->pesanan->item->where('penjual_id', $this->penjual_id)->values();
        $waktu = fn ($w) => $w?->translatedFormat('j M, H.i');

        return [
            'id' => $this->id,
            'pesanan_id' => $this->pesanan_id,
            'kode' => $this->pesanan->kode,
            'status' => $this->status->value,
            'selesai' => $this->pesanan->selesai_pada !== null,
            'pembeli' => $this->pesanan->user->name,
            'alamat' => $this->pesanan->alamat_kirim,
            'kirim' => RencanaPesanan::labelWaktu($this->pesanan->kirim_mulai, $this->pesanan->kirim_selesai),
            'kurir' => $this->pesanan->kurir->label(),
            'resi' => $this->resi,
            'dibayar_pada' => $waktu($this->pesanan->dibayar_pada),
            'dikirim_pada' => $waktu($this->dikirim_pada),
            'tiba_pada' => $waktu($this->tiba_pada),
            'item' => $item->map(fn ($i) => [
                'nama' => $i->nama,
                'jumlah' => $i->jumlah,
                'satuan' => $i->satuan,
                'subtotal' => $i->subtotal,
                'kategori' => $i->produk->kategori,
                'foto' => $i->produk->foto ? url($i->produk->foto) : null,
            ]),
            'total' => $item->sum('subtotal'),
        ];
    }
}

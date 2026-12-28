<?php

namespace App\Http\Resources;

use App\Enums\MetodeBayar;
use App\Enums\StatusPesanan;
use App\Models\Pesanan;
use App\Support\RencanaPesanan;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Pesanan */
class PesananResource extends JsonResource
{
    /** Relasi yang harus dimuat lebih dulu. */
    public const RELASI = ['item.produk', 'item.penjual', 'item.ulasan', 'pengiriman.penjual', 'laporan'];

    public function toArray(Request $request): array
    {
        $waktu = fn ($w) => $w?->translatedFormat('j M, H.i');

        return [
            'id' => $this->id,
            'kode' => $this->kode,
            'status' => $this->status->value,
            'label' => $this->status->label(),
            'dibuat' => $this->created_at->isToday() ? 'Hari ini' : $this->created_at->translatedFormat('j M'),
            'tiba' => RencanaPesanan::labelWaktu($this->kirim_mulai, $this->kirim_selesai),
            'alamat' => $this->alamat_kirim,
            'kurir' => $this->kurir->label(),
            'item' => $this->item->map(fn ($i) => [
                'id' => $i->id,
                'penjual' => $i->penjual->nama,
                'bintang' => $i->ulasan?->bintang,
                'nama' => $i->nama,
                'jumlah' => $i->jumlah,
                'satuan' => $i->satuan,
                'subtotal' => $i->subtotal,
                'kategori' => $i->produk->kategori,
                'foto' => $i->produk->foto ? url($i->produk->foto) : null,
            ]),
            'subtotal' => $this->subtotal,
            'ongkir' => $this->ongkir,
            'biaya_layanan' => $this->biaya_layanan,
            'total' => $this->total,
            'metode' => $this->metode_bayar?->label(),
            'bayar_sebelum' => $this->bayar_sebelum?->format('H.i'),
            'dibayar_pada' => $waktu($this->dibayar_pada),
            'selesai_pada' => $waktu($this->selesai_pada),
            'pengiriman' => $this->pengiriman->map(fn ($p) => [
                'penjual' => $p->penjual->nama,
                'penjual_id' => $p->penjual_id,
                'resi' => $p->resi,
                'dikirim_pada' => $waktu($p->dikirim_pada),
                'tiba_pada' => $waktu($p->tiba_pada),
            ]),
            'dilaporkan' => $this->laporan !== null,
            'pilihan_bayar' => $this->status === StatusPesanan::MenungguPembayaran
                ? array_map(fn (MetodeBayar $m) => ['kode' => $m->value, 'nama' => $m->label(), 'keterangan' => $m->keterangan()], MetodeBayar::cases())
                : [],
        ];
    }
}

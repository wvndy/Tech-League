<?php

namespace App\Http\Resources;

use App\Ai\Tools\UsulkanJawaban;
use App\Ai\Tools\UsulkanListing;
use App\Ai\Tools\UsulkanPesanan;
use App\Enums\Kurir;
use App\Enums\StatusApproval;
use App\Enums\StatusRun;
use App\Models\AgentRun;
use App\Models\Approval;
use App\Models\Produk;
use App\Support\RencanaPesanan;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Arr;
use Illuminate\Support\Collection;

/** @mixin AgentRun */
class AgentRunResource extends JsonResource
{
    /** Relasi yang harus dimuat lebih dulu. */
    public const RELASI = ['langkah', 'approvals.pesanan'];

    private const JUDUL = [
        'cari_produk' => 'Mencari di katalog',
        'lihat_katalog' => 'Melihat semua barang',
        'cek_stok' => 'Memeriksa stok',
        'cek_masa_layak' => 'Memeriksa masa layak',
        'harga_acuan_bapanas' => 'Membandingkan harga',
        'riwayat_penjual' => 'Memeriksa riwayat penjual',
        'usulkan_pesanan' => 'Menyusun draf',
        'baca_penawaran' => 'Membaca penawaran',
        'usulkan_jawaban' => 'Menyusun rekomendasi',
        'baca_foto' => 'Mengenali foto',
        'transkrip_suara' => 'Menulis ulang suara',
        'cari_komoditas' => 'Mencocokkan harga acuan',
        'usulkan_listing' => 'Menyusun draf',
        'baca_kasus' => 'Membaca kasus',
        'cek_pengiriman' => 'Memeriksa pengiriman',
        'baca_foto_bukti' => 'Melihat foto bukti',
        'usulkan_tindakan' => 'Menyusun usulan',
    ];

    public function toArray(Request $request): array
    {
        $draf = $this->approvals->sortByDesc('created_at')->first();

        return [
            'id' => $this->id,
            'status' => $this->status->value,
            'masukan' => $this->masukan,
            // tanya_pengguna sudah tampil sebagai percakapan, jadi tidak diulang sebagai langkah.
            'langkah' => $this->langkah->sortBy('id')->where('tool', '!=', 'tanya_pengguna')->values()->map(fn ($l) => [
                'id' => $l->id,
                'tool' => $l->tool,
                'judul' => self::JUDUL[$l->tool] ?? $l->tool,
                'ringkasan' => $l->ringkasan,
                'status' => $l->status->value,
            ]),
            'riwayat' => collect($this->riwayat)->map(fn ($r) => [
                'teks' => $r['teks'],
                'jawaban' => $r['jawaban'],
                'setelah' => $r['setelah'],
            ]),
            'pertanyaan' => collect($this->pertanyaan['daftar'] ?? [])->map(fn ($t) => ['teks' => $t['teks'], 'pilihan' => $t['pilihan']]),
            'alasan_gagal' => $this->alasan_gagal,
            'produk_id' => $this->produk_id,
            'temuan' => $this->temuan(),
            'draf' => $draf?->aksi === UsulkanPesanan::AKSI ? $this->draf($draf) : null,
            'jawaban' => $draf?->aksi === UsulkanJawaban::AKSI ? ['id' => $draf->id, ...$draf->payload] : null,
            'listing' => $draf?->aksi === UsulkanListing::AKSI ? ['id' => $draf->id, ...Arr::except($draf->payload, ['isi', 'panen_pada'])] : null,
        ];
    }

    /**
     * Hanya saat agen selesai menjawab dengan teks. Saat agen bertanya, menyusun draf, atau pesanannya
     * sudah dibuat, tombol keranjang di chat bisa membuat orang membeli dua kali.
     */
    private function temuan(): Collection|array
    {
        if (! $this->temuan || $this->status !== StatusRun::ButuhJawaban || ($this->pertanyaan['lewat_tool'] ?? true)) {
            return [];
        }
        $produk = Produk::tersedia()->whereKey($this->temuan)->with(ProdukResource::RELASI)->get()->keyBy('id');

        return collect($this->temuan)->map(fn ($id) => $produk->get($id))->filter()->values()->mapInto(ProdukResource::class);
    }

    private function draf(Approval $draf): array
    {
        $isi = $draf->payload;
        $produk = Produk::whereKey(array_column($isi['item'], 'produk_id'))->with(ProdukResource::RELASI)->get()->keyBy('id');

        return [
            'id' => $draf->id,
            'status' => $draf->status->value,
            'waktu' => RencanaPesanan::labelWaktu($isi['kirim_mulai'], $isi['kirim_selesai']),
            'kurir' => ['nama' => Kurir::from($isi['kurir'])->label(), 'keterangan' => Kurir::from($isi['kurir'])->keterangan()],
            'item' => array_map(fn ($i) => [
                'produk' => new ProdukResource($produk[$i['produk_id']]),
                'jumlah' => $i['jumlah'],
                'harga' => $i['harga'],
                'subtotal' => $i['subtotal'],
            ], $isi['item']),
            'subtotal' => $isi['subtotal'],
            'ongkir' => $isi['ongkir'],
            'biaya_layanan' => $isi['biaya_layanan'],
            'hemat' => $isi['total_acuan'] - $isi['subtotal'],
            'total' => $isi['total'],
            'pilihan_waktu' => $draf->status === StatusApproval::Menunggu ? $this->pilihanWaktu($produk, $isi['tanggal']) : [],
            'pesanan' => $draf->pesanan ? [
                'id' => $draf->pesanan->id,
                'kode' => $draf->pesanan->kode,
                'status' => $draf->pesanan->status->value,
                'bayar_sebelum' => $draf->pesanan->bayar_sebelum->format('H.i'),
            ] : null,
        ];
    }

    /** Untuk layar 17: sehari sebelum sampai sehari sesudah tanggal draf, selama semua barang masih layak. */
    private function pilihanWaktu(Collection $produk, string $tanggal): array
    {
        $tanggal = CarbonImmutable::parse($tanggal);
        $pilihan = RencanaPesanan::pilihanWaktu($tanggal->subDay(), $tanggal->addDay()->min($produk->min('layak_sampai')));

        return array_column($pilihan, 'label');
    }
}

<?php

namespace App\Support;

use App\Ai\AgenJala;
use App\Enums\JenisKasus;
use App\Enums\StatusPengiriman;
use App\Models\Kasus;
use App\Models\Pengiriman;
use App\Models\Penjual;
use App\Models\Pesanan;
use App\Models\PesananItem;
use App\Models\Produk;

/** Bukti dibaca dari database setiap kali dibuka, jadi admin dan agen melihat angka yang sama. */
class BuktiKasus
{
    /** @return list<array{0: string, 1: string}> */
    public static function untuk(Kasus $kasus): array
    {
        $kasus->loadMissing(['produk.penjual.user', 'produk.acuan', 'produk.penilaian', 'pesanan.pengiriman.penjual.user']);

        return match ($kasus->jenis) {
            JenisKasus::Harga => $kasus->produk ? self::harga($kasus->produk) : [],
            JenisKasus::Kedaluwarsa => $kasus->produk ? self::kedaluwarsa($kasus->produk) : [],
            JenisKasus::Pengiriman => $kasus->pesanan ? self::pengiriman($kasus->pesanan) : [],
            JenisKasus::Sengketa => $kasus->pesanan ? self::sengketa($kasus, $kasus->pesanan) : [],
        };
    }

    private static function harga(Produk $p): array
    {
        return [
            ['Akun penjual', self::akun($p->penjual)],
            ['Riwayat jual', RencanaPesanan::angka($p->penjual->jumlah_terjual).' pesanan selesai'],
            ['Penawaran untuk produk', self::banyak($p->penawaran()->count())],
            ['Pembeli terdampak', self::banyak(self::terjual($p)->distinct()->count('pesanan_id'), 'pesanan')],
        ];
    }

    private static function kedaluwarsa(Produk $p): array
    {
        $minggu = (float) self::terjual($p)->where('created_at', '>=', now()->subWeek())->sum('jumlah');

        return [
            ['Masa layak', 'Habis '.$p->layak_sampai->translatedFormat('l j M')],
            ['Stok tersisa', RencanaPesanan::angka($p->stok)." {$p->satuan}"],
            ['Terjual 7 hari ini', RencanaPesanan::angka($minggu)." {$p->satuan}"],
            ['Penawaran menunggu', self::banyak(JawabanPenawaran::menunggu($p)->count())],
            ['Penjual', self::akun($p->penjual)],
        ];
    }

    private static function pengiriman(Pesanan $p): array
    {
        $jam = (int) $p->dibayar_pada->diffInHours(now());

        return [
            ['Dibayar', $p->dibayar_pada->translatedFormat('j M, H.i')." ({$jam} jam lalu)"],
            ['Jadwal kirim', RencanaPesanan::labelWaktu($p->kirim_mulai, $p->kirim_selesai)],
            ...self::kiriman($p),
            ['Dana', self::rupiah($p->total).' ditahan (simulasi)'],
        ];
    }

    private static function sengketa(Kasus $k, Pesanan $p): array
    {
        return [
            ['Keluhan', AgenJala::samarkan((string) $k->keluhan)],
            ['Dilaporkan', $k->created_at->translatedFormat('j M, H.i')],
            ...self::kiriman($p),
            ['Dana', self::rupiah($p->total).($p->selesai_pada ? ' sudah diputuskan' : ' ditahan (simulasi)')],
        ];
    }

    private static function kiriman(Pesanan $p): array
    {
        return $p->pengiriman->flatMap(function (Pengiriman $k) {
            $semua = Pengiriman::where('penjual_id', $k->penjual_id);
            $belum = (clone $semua)->where('status', StatusPengiriman::Menunggu)->count();

            return [
                ["Antar {$k->penjual->nama}", match (true) {
                    $k->tiba_pada !== null => 'Sampai '.$k->tiba_pada->format('d/m H:i'),
                    $k->dikirim_pada !== null => 'Berangkat '.$k->dikirim_pada->format('d/m H:i'),
                    default => 'Belum berangkat',
                }],
                ["Riwayat {$k->penjual->nama}", self::akun($k->penjual).", {$belum} dari {$semua->count()} pesanan belum diantar"],
            ];
        })->all();
    }

    private static function akun(Penjual $p): string
    {
        $hari = (int) $p->user->created_at->diffInDays(now());

        return ($hari ? "Umur {$hari} hari, " : 'Akun baru hari ini, ').($p->rating ? 'rating '.number_format($p->rating, 1, ',')." dari {$p->jumlah_ulasan} ulasan" : 'belum ada ulasan');
    }

    private static function terjual(Produk $p)
    {
        return PesananItem::where('produk_id', $p->id)->whereHas('pesanan', fn ($q) => $q->whereNotNull('dibayar_pada'));
    }

    private static function banyak(int $n, string $satuan = 'penawaran'): string
    {
        return $n === 0 ? 'Tidak ada' : "{$n} {$satuan}";
    }

    public static function rupiah(int $n): string
    {
        return 'Rp'.number_format($n, 0, ',', '.');
    }
}

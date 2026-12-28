<?php

namespace App\Support;

use App\Enums\JenisKasus;
use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
use App\Enums\Tindakan;
use App\Exceptions\RencanaDitolak;
use App\Models\AuditLog;
use App\Models\Kasus;
use App\Models\Pemberitahuan;
use App\Models\Penjual;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;

/** Menjalankan satu tindakan yang sudah disetujui admin. Dipanggil di dalam transaksi, dengan kasus terkunci. */
class PelaksanaTindakan
{
    public static function jalankan(Kasus $kasus, Tindakan $tindakan, User $admin): void
    {
        if (! in_array($tindakan, Tindakan::untuk($kasus->jenis), true)) {
            throw new RencanaDitolak('Tindakan ini tidak berlaku untuk kasus ini.');
        }

        match ($tindakan) {
            Tindakan::NonaktifkanProduk => self::nonaktifkan($kasus),
            Tindakan::MintaPerbaikanHarga => self::mintaHarga($kasus),
            Tindakan::SarankanPotongan => self::sarankan($kasus),
            Tindakan::IngatkanKirim => self::ingatkan($kasus),
            Tindakan::KembalikanDana => self::kembalikan($kasus),
            Tindakan::TeruskanDana => self::teruskan($kasus),
        };

        $rincian = match ($tindakan) {
            Tindakan::KembalikanDana, Tindakan::TeruskanDana => BuktiKasus::rupiah($kasus->pesanan->total)." simulasi, {$kasus->pesanan->kode}",
            Tindakan::IngatkanKirim => $kasus->pesanan->kode,
            default => "{$kasus->produk->nama}, {$kasus->produk->penjual->nama}",
        };
        AuditLog::catat($admin, "kasus.{$tindakan->value}", "{$tindakan->judul()}: {$rincian}", $kasus);
    }

    private static function produk(Kasus $kasus): Produk
    {
        $produk = Produk::lockForUpdate()->find($kasus->produk_id);

        return $produk?->aktif ? $produk : throw new RencanaDitolak('Produknya sudah tidak aktif.');
    }

    private static function pesanan(Kasus $kasus, array $status): Pesanan
    {
        $pesanan = Pesanan::lockForUpdate()->with(['item', 'pengiriman.penjual'])->find($kasus->pesanan_id);
        if (! $pesanan || ! in_array($pesanan->status, $status, true)) {
            throw new RencanaDitolak('Status pesanannya sudah berubah. Periksa lagi kasusnya.');
        }
        $kasus->setRelation('pesanan', $pesanan);

        return $pesanan;
    }

    private static function nonaktifkan(Kasus $kasus): void
    {
        $p = self::produk($kasus);
        $p->update(['aktif' => false]);
        self::kabari($kasus, $p->penjual, "{$p->nama} dinonaktifkan admin", 'Produk ini tidak tampil lagi di katalog setelah admin memeriksa harga atau masa layaknya.');
    }

    private static function mintaHarga(Kasus $kasus): void
    {
        $p = self::produk($kasus);
        self::kabari($kasus, $p->penjual, 'Periksa harga '.mb_strtolower($p->nama), "Harga {$p->nama} ".BuktiKasus::rupiah($p->harga)." per {$p->satuan}, sedangkan acuannya ".BuktiKasus::rupiah((int) $p->hargaAcuan()).'. Buat listing baru dengan harga yang wajar.');
    }

    private static function sarankan(Kasus $kasus): void
    {
        $p = self::produk($kasus);
        self::kabari($kasus, $p->penjual, "{$p->nama} hampir lewat masa layak", 'Masih ada '.RencanaPesanan::angka($p->stok)." {$p->satuan}, layak sampai {$p->layak_sampai->translatedFormat('l j M')}. Pertimbangkan menerima penawaran yang lebih rendah.");
    }

    private static function ingatkan(Kasus $kasus): void
    {
        $pesanan = self::pesanan($kasus, [StatusPesanan::Dibayar, StatusPesanan::Diproses]);
        foreach ($pesanan->pengiriman->where('status', StatusPengiriman::Menunggu) as $k) {
            self::kabari($kasus, $k->penjual, "Pesanan {$pesanan->kode} belum diantar", 'Pembeli sudah membayar. Antar barangnya, lalu tandai berangkat di tab Pesanan.');
        }
    }

    private static function kembalikan(Kasus $kasus): void
    {
        $sengketa = $kasus->jenis === JenisKasus::Sengketa;
        $pesanan = self::pesanan($kasus, $sengketa ? [StatusPesanan::Tiba] : [StatusPesanan::Dibayar, StatusPesanan::Diproses]);
        if (! $sengketa) {
            if ($pesanan->pengiriman->contains(fn ($k) => $k->status !== StatusPengiriman::Menunggu)) {
                throw new RencanaDitolak('Sebagian barang sudah dikirim, jadi dananya belum bisa dikembalikan.');
            }
            // Barang belum berangkat, jadi stoknya kembali ke penjual.
            foreach ($pesanan->item->sortBy('produk_id') as $item) {
                Produk::whereKey($item->produk_id)->increment('stok', $item->jumlah);
            }
        }
        $pesanan->update(['status' => StatusPesanan::Dikembalikan, 'selesai_pada' => now()]);
        Pemberitahuan::untuk($pesanan->user_id, 'Dana dikembalikan', BuktiKasus::rupiah($pesanan->total)." untuk {$pesanan->kode} (simulasi).", 'wallet', "/pesanan/{$pesanan->id}", $kasus->id);
        foreach ($pesanan->pengiriman as $k) {
            self::kabari($kasus, $k->penjual, "Dana {$pesanan->kode} dikembalikan", $sengketa ? 'Admin mengabulkan laporan pembeli. Dana pesanan ini kembali ke pembeli.' : 'Pesanan ditutup karena belum dikirim. Jangan kirim barangnya, stokmu sudah dikembalikan.');
        }
    }

    private static function teruskan(Kasus $kasus): void
    {
        $pesanan = self::pesanan($kasus, [StatusPesanan::Tiba]);
        $pesanan->update(['status' => StatusPesanan::Selesai, 'selesai_pada' => now()]);
        Pemberitahuan::untuk($pesanan->user_id, 'Laporanmu selesai ditinjau', "Admin meneruskan dana {$pesanan->kode} ke penjual.", 'shield', "/pesanan/{$pesanan->id}", $kasus->id);
        foreach ($pesanan->pengiriman as $k) {
            self::kabari($kasus, $k->penjual, "Dana {$pesanan->kode} diteruskan", 'Admin sudah meninjau laporan pembeli. Dana pesanan ini masuk ke tokomu (simulasi).');
        }
    }

    private static function kabari(Kasus $kasus, Penjual $penjual, string $judul, string $isi): void
    {
        Pemberitahuan::untuk($penjual->user_id, $judul, $isi, 'alert', '/toko/produk', $kasus->id);
    }
}

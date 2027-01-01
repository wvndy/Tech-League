<?php

namespace App\Support;

use App\Enums\StatusPenawaran;
use App\Exceptions\RencanaDitolak;
use App\Models\AuditLog;
use App\Models\KeranjangItem;
use App\Models\Pemberitahuan;
use App\Models\Penawaran;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Support\Collection;

/**
 * Satu-satunya tempat jawaban penawaran diperiksa dan dikirim, baik dari agen
 * maupun dari penjual langsung. Harga jual dan stok selalu dari database.
 */
class JawabanPenawaran
{
    public const KEPUTUSAN = ['terima', 'balik', 'tolak'];

    /** Penawaran yang dinilai agen dalam satu run. */
    public const MAKS = 20;

    /** Pilihan yang ditawarkan ke penjual saat stok kurang, dan kolom yang dipakai mengurutkannya. */
    public const PRIORITAS = ['Harga tertinggi' => 'harga', 'Pembeli rutin' => 'pembeli_jumlah_pesanan', 'Permintaan terbesar' => 'jumlah'];

    /** @return Collection<int, Penawaran> */
    public static function menunggu(Produk $produk): Collection
    {
        return $produk->penawaran()->where('status', StatusPenawaran::Menunggu)->orderBy('id')->limit(self::MAKS)->get();
    }

    /** Stok dikurangi yang sudah dijanjikan ke pembeli lain dan belum dipesan. */
    public static function stokBebas(Produk $produk): float
    {
        return $produk->bisaDibeli() ? round(max(0, $produk->stok - $produk->penawaran()->mengikat()->sum('jumlah')), 2) : 0.0;
    }

    /**
     * Penawaran yang kebagian stok untuk tiap prioritas. Jumlahnya tidak dipecah, yang tidak muat dilewati.
     *
     * @return array<string, list<int>>
     */
    public static function kebagianStok(Produk $produk): array
    {
        $daftar = self::menunggu($produk);
        $bebas = self::stokBebas($produk);

        return array_map(function (string $kolom) use ($daftar, $bebas) {
            $sisa = $bebas;

            return $daftar->sortBy([[$kolom, 'desc'], ['harga', 'desc'], ['id', 'asc']])->filter(function (Penawaran $p) use (&$sisa) {
                $muat = $p->jumlah <= $sisa;
                $sisa = $muat ? round($sisa - $p->jumlah, 2) : $sisa;

                return $muat;
            })->pluck('id')->values()->all();
        }, self::PRIORITAS);
    }

    /** @param  list<array{penawaran_id: int, keputusan: string, harga_balik?: ?int, alasan?: ?string}>  $jawaban */
    public static function susun(Produk $produk, array $jawaban): array
    {
        $daftar = $produk->penawaran()->whereKey(array_column($jawaban, 'penawaran_id'))->where('status', StatusPenawaran::Menunggu)->get()->keyBy('id');
        $item = [];
        foreach ($jawaban as $j) {
            $p = $daftar[$j['penawaran_id']] ?? throw new RencanaDitolak('Ada penawaran yang sudah dijawab atau dibatalkan pembeli.');
            $balik = $j['keputusan'] === 'balik' ? (int) ($j['harga_balik'] ?? 0) : null;
            if ($balik !== null && ($balik <= $p->harga || $balik > $produk->harga)) {
                throw new RencanaDitolak('Harga tawar balik harus di atas tawaran pembeli dan paling tinggi sama dengan harga jualmu.');
            }
            $harga = $balik ?? $p->harga;
            $item[] = [
                'penawaran_id' => $p->id,
                'keputusan' => $j['keputusan'],
                'harga_balik' => $balik,
                'alasan' => $j['alasan'] ?? null,
                'jumlah' => $p->jumlah,
                'nilai' => $j['keputusan'] === 'tolak' ? 0 : (int) round($harga * $p->jumlah),
            ];
        }

        $terpakai = round(array_sum(array_map(fn ($i) => $i['keputusan'] === 'tolak' ? 0 : $i['jumlah'], $item)), 2);
        $bebas = self::stokBebas($produk);
        if ($terpakai > $bebas) {
            throw new RencanaDitolak('Stok yang bisa dijanjikan tinggal '.RencanaPesanan::angka($bebas)." {$produk->satuan}, sedangkan jawaban ini butuh ".RencanaPesanan::angka($terpakai)." {$produk->satuan}.");
        }

        return [
            'item' => $item,
            'stok' => $bebas,
            'terpakai' => $terpakai,
            'sisa' => round($bebas - $terpakai, 2),
            'hasil' => array_sum(array_column($item, 'nilai')),
        ];
    }

    /** Dipanggil di dalam transaksi, setelah penjual menyetujui dan susun() lolos. */
    public static function kirim(array $rencana, User $penjual, ?string $approvalId = null): void
    {
        foreach ($rencana['item'] as $i) {
            $p = Penawaran::lockForUpdate()->findOrFail($i['penawaran_id']);
            $p->update([
                'status' => match ($i['keputusan']) {
                    'terima' => StatusPenawaran::Sepakat,
                    'balik' => StatusPenawaran::Balik,
                    'tolak' => StatusPenawaran::Tolak,
                },
                'harga_balik' => $i['harga_balik'],
                'approval_id' => $approvalId,
                'dijawab_pada' => now(),
            ]);
            if ($p->status === StatusPenawaran::Sepakat) {
                self::masukKeranjang($p);
            }
            AuditLog::catat($penjual, 'penawaran.dijawab', "Penawaran dijawab: {$i['keputusan']}", $p, ['harga_balik' => $i['harga_balik']]);
            [$judul, $isi] = match ($i['keputusan']) {
                'terima' => ['Tawaranmu diterima', "{$p->produk->nama} sudah masuk keranjang dengan harga sepakat."],
                'balik' => ['Penjual menawar balik', "{$p->produk->nama}, ".BuktiKasus::rupiah((int) $i['harga_balik'])." per {$p->produk->satuan}."],
                'tolak' => ['Tawaranmu belum diterima', "Penawaran {$p->produk->nama} tidak disetujui."],
            };
            Pemberitahuan::untuk($p->pembeli_id, $judul, $isi, 'tag', $i['keputusan'] === 'terima' ? '/keranjang' : '/pesanan');
        }
    }

    public static function masukKeranjang(Penawaran $p): void
    {
        KeranjangItem::updateOrCreate(['user_id' => $p->pembeli_id, 'produk_id' => $p->produk_id], ['jumlah' => $p->jumlah, 'penawaran_id' => $p->id]);
    }
}

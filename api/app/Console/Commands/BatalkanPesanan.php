<?php

namespace App\Console\Commands;

use App\Enums\StatusPesanan;
use App\Models\AuditLog;
use App\Models\Pemberitahuan;
use App\Models\Pesanan;
use App\Models\Produk;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class BatalkanPesanan extends Command
{
    protected $signature = 'jala:batalkan-pesanan';

    protected $description = 'Batalkan pesanan yang lewat batas bayar dan kembalikan stoknya';

    public function handle(): int
    {
        $lewat = fn () => Pesanan::where('status', StatusPesanan::MenungguPembayaran)->where('bayar_sebelum', '<=', now());

        foreach ($lewat()->pluck('id') as $id) {
            DB::transaction(function () use ($lewat, $id) {
                // Diperiksa lagi setelah terkunci, karena bisa saja baru dibayar.
                $pesanan = $lewat()->whereKey($id)->lockForUpdate()->with('item')->first();
                if (! $pesanan) {
                    return;
                }
                foreach ($pesanan->item->sortBy('produk_id') as $item) {
                    Produk::whereKey($item->produk_id)->increment('stok', $item->jumlah);
                }
                $pesanan->update(['status' => StatusPesanan::Dibatalkan]);
                AuditLog::catat(null, 'pesanan.batal_otomatis', "Pesanan {$pesanan->kode} tidak dibayar tepat waktu", $pesanan);
                Pemberitahuan::untuk($pesanan->user_id, 'Pesanan batal', "{$pesanan->kode} tidak dibayar tepat waktu.", 'clock', "/pesanan/{$pesanan->id}");
            });
        }

        return self::SUCCESS;
    }
}

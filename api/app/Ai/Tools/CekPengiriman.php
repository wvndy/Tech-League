<?php

namespace App\Ai\Tools;

use App\Enums\StatusPengiriman;
use App\Support\RencanaPesanan;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Tools\Request;

class CekPengiriman extends ToolJala
{
    public function description(): string
    {
        return 'Periksa resi dan waktu kirim pesanan di kasus ini.';
    }

    public function schema(JsonSchema $schema): array
    {
        return [];
    }

    public function handle(Request $request): string
    {
        $pesanan = $this->run->kasus->pesanan()->with('pengiriman.penjual')->first();
        if (! $pesanan) {
            return $this->tolak('Pesanannya tidak ditemukan.', 'Lanjutkan dengan bukti yang ada.');
        }

        $belum = $pesanan->pengiriman->where('status', StatusPengiriman::Menunggu);
        $this->perhatian = $belum->isNotEmpty();
        $this->ringkasan = $belum->isEmpty()
            ? 'Semua barang sudah dikirim'
            : $this->teks($belum->pluck('penjual.nama')->implode(', ')).' belum mengisi resi, '.(int) $pesanan->dibayar_pada->diffInHours(now()).' jam sejak dibayar';

        return $this->hasil([
            'status_pesanan' => $pesanan->status->label(),
            'jam_sejak_dibayar' => (int) $pesanan->dibayar_pada->diffInHours(now()),
            'jadwal_kirim' => RencanaPesanan::labelWaktu($pesanan->kirim_mulai, $pesanan->kirim_selesai),
            'pengiriman' => $pesanan->pengiriman->map(fn ($k) => [
                'penjual' => $this->teks($k->penjual->nama),
                'status' => $k->status->value,
                'resi' => $k->resi,
                'dikirim_pada' => $k->dikirim_pada?->format('Y-m-d H:i'),
                'tiba_pada' => $k->tiba_pada?->format('Y-m-d H:i'),
            ]),
        ]);
    }
}

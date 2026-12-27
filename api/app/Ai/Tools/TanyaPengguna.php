<?php

namespace App\Ai\Tools;

use App\Ai\AgenJala;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Concerns\InteractsWithApprovals;
use Laravel\Ai\Contracts\Approvable;
use Laravel\Ai\Tools\Request;

/**
 * Menghentikan run sampai pengguna menjawab. Mekanisme persetujuan tool dipakai
 * supaya riwayat percakapan tersimpan utuh dan run bisa dilanjutkan.
 */
class TanyaPengguna extends ToolJala implements Approvable
{
    use InteractsWithApprovals;

    public const TOPIK = ['pecah_penjual', 'prioritas', 'waktu', 'jumlah', 'satuan', 'penyimpanan', 'lainnya'];

    public function description(): string
    {
        return 'Tanya pengguna jika informasi kurang atau perlu keputusannya. Wajib sebelum satu jenis barang dipecah ke lebih dari satu penjual, dan sebelum memilih pembeli saat stok kurang.';
    }

    public function schema(JsonSchema $schema): array
    {
        return ['pertanyaan' => $schema->array()->items($schema->object([
            'teks' => $schema->string()->description('Satu kalimat tanya yang pendek.')->required(),
            'topik' => $schema->string()->enum(self::TOPIK)->required(),
            'pilihan' => $schema->array()->items($schema->string())->description('2 sampai 4 jawaban pendek yang bisa langsung dipilih.')->required(),
        ]))->description('1 sampai 4 pertanyaan.')->required()];
    }

    /** Hanya berjalan setelah pengguna menjawab. */
    public function handle(Request $request): string
    {
        $terakhir = collect($this->run->riwayat)->last();
        $this->ringkasan = 'Dijawab pengguna';

        return $this->hasil(['pertanyaan' => $terakhir['teks'] ?? '', 'jawaban_pengguna' => AgenJala::samarkan($terakhir['jawaban'] ?? '')]);
    }
}

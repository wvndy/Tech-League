<?php

namespace App\Ai\Tools;

use App\Enums\StatusApproval;
use App\Exceptions\RencanaDitolak;
use App\Models\AgentRun;
use App\Models\AuditLog;
use App\Support\RencanaPesanan;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Laravel\Ai\Tools\Request;

/** Membuat draf yang menunggu persetujuan. Tool ini tidak pernah membuat pesanan. */
class UsulkanPesanan extends ToolJala
{
    public const AKSI = 'buat_pesanan';

    public function description(): string
    {
        return 'Serahkan draf pesanan untuk diperiksa pengguna. Server menghitung harga, ongkos, dan total. Panggil sekali, dengan semua barang sekaligus.';
    }

    public function schema(JsonSchema $schema): array
    {
        return [
            'item' => $schema->array()->items($schema->object([
                'produk_id' => $schema->integer()->required(),
                'jumlah' => $schema->number()->description('Dalam satuan jual produk.')->required(),
            ]))->required(),
            'tanggal_kirim' => $schema->string()->description('Format YYYY-MM-DD.')->required(),
            'jam' => $schema->string()->enum(array_keys(RencanaPesanan::SLOT))->description('pagi 07.00-09.00, sore 15.00-17.00. Pakai pagi jika pengguna tidak menyebut jam.')->required(),
        ];
    }

    public function handle(Request $request): string
    {
        $data = $request->validate([
            'item' => ['required', 'array', 'min:1', 'max:20'],
            'item.*.produk_id' => ['required', 'integer'],
            'item.*.jumlah' => ['required', 'numeric', 'gt:0', 'max:99999'],
            'tanggal_kirim' => ['required', 'date_format:Y-m-d'],
            'jam' => ['required', Rule::in(array_keys(RencanaPesanan::SLOT))],
        ]);

        if ($this->run->punyaDraf()) {
            return $this->tolak('Draf sudah dibuat di run ini.');
        }

        try {
            $rencana = RencanaPesanan::susun($data['item'], $data['tanggal_kirim'], $data['jam']);
        } catch (RencanaDitolak $e) {
            return $this->tolak($e->getMessage());
        }

        if (RencanaPesanan::terpecah($rencana) && ! $this->sudahDitanyaSoalPecah()) {
            return $this->tolak('Satu jenis barang dipecah ke lebih dari satu penjual. Pengguna belum ditanya.', 'Panggil tanya_pengguna dengan topik pecah_penjual, lalu usulkan lagi.');
        }

        DB::transaction(function () use ($rencana) {
            $draf = $this->run->approvals()->create([
                'user_id' => $this->run->user_id,
                'aksi' => self::AKSI,
                'payload' => $rencana,
                'status' => StatusApproval::Menunggu,
            ]);
            AuditLog::catat(null, 'agen.usulkan_pesanan', 'Agen menyusun draf pesanan', $draf, ['run' => $this->run->id, 'total' => $rencana['total']]);
        });
        $this->ringkasan = count($rencana['item']).' barang, menunggu persetujuanmu';

        return $this->hasil(['pesan' => 'Draf dibuat dan menunggu persetujuan pengguna.']);
    }

    private function tolak(string $alasan, string $saran = 'Perbaiki susunannya atau tanya pengguna.'): string
    {
        $this->ringkasan = $alasan;
        $this->perhatian = true;

        return $this->hasil(['ditolak_server' => $alasan, 'saran' => $saran]);
    }

    /** Jawaban di run sebelumnya ikut dihitung jika draf ini lanjutan percakapan yang sama. */
    private function sudahDitanyaSoalPecah(): bool
    {
        $percakapan = $this->run->conversation_id;

        return AgentRun::whereKey($this->run->id)
            ->when($percakapan, fn ($q) => $q->orWhere(fn ($q) => $q->where('conversation_id', $percakapan)->where('user_id', $this->run->user_id)))
            ->get(['id', 'riwayat'])
            ->flatMap(fn (AgentRun $run) => $run->riwayat ?? [])
            ->contains(fn (array $r) => in_array('pecah_penjual', $r['topik'] ?? [], true));
    }
}

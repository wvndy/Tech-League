<?php

namespace App\Ai\Tools;

use App\Enums\JenisKasus;
use App\Enums\StatusApproval;
use App\Enums\Tindakan;
use App\Models\AuditLog;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Illuminate\Support\Facades\DB;
use Laravel\Ai\Tools\Request;

/** Hanya menyimpan usulan. Tindakannya dijalankan PelaksanaTindakan setelah admin setuju. */
class UsulkanTindakan extends ToolJala
{
    public const AKSI = 'tindak_kasus';

    public function description(): string
    {
        return 'Kirim usulan tindakan ke admin. Panggil setelah semua bukti diperiksa.';
    }

    public function schema(JsonSchema $schema): array
    {
        return [
            'ketidakpastian' => $schema->string()->description('Hal yang belum bisa dipastikan dari bukti.')->required(),
            'tindakan' => $schema->array()->items($schema->object([
                'kode' => $schema->string()->enum($this->boleh())->required(),
                'alasan' => $schema->string()->required(),
            ]))->required(),
        ];
    }

    public function handle(Request $request): string
    {
        $data = $request->validate([
            'ketidakpastian' => ['required', 'string'],
            'tindakan' => ['required', 'array', 'min:1', 'max:2'],
            'tindakan.*.kode' => ['required', 'string', 'distinct'],
            'tindakan.*.alasan' => ['required', 'string'],
        ]);
        $kode = array_column($data['tindakan'], 'kode');

        if (! $this->run->langkah()->where('tool', 'baca_kasus')->exists()) {
            return $this->tolak('Bukti belum dibaca.', 'Panggil baca_kasus dulu.');
        }
        if (array_diff($kode, $this->boleh())) {
            return $this->tolak('Ada tindakan yang tidak berlaku untuk kasus ini.', 'Pilih dari: '.implode(', ', $this->boleh()).'.');
        }
        // Dua tindakan yang saling meniadakan tidak boleh diusulkan bersama.
        if (count($kode) > 1 && in_array($this->run->kasus->jenis, [JenisKasus::Sengketa, JenisKasus::Pengiriman], true)) {
            return $this->tolak('Tindakannya saling bertentangan.', 'Pilih satu saja.');
        }

        DB::transaction(function () use ($data) {
            // Usulan kedua di run yang sama menggantikan yang pertama.
            $this->run->approvals()->where('status', StatusApproval::Menunggu)->update(['status' => StatusApproval::Ditolak]);
            $draf = $this->run->approvals()->create([
                'user_id' => $this->run->user_id,
                'aksi' => self::AKSI,
                'payload' => [
                    'ketidakpastian' => $this->teks($data['ketidakpastian'], 300),
                    'item' => array_map(fn ($t) => ['kode' => $t['kode'], 'alasan' => $this->teks($t['alasan'], 160)], $data['tindakan']),
                ],
                'status' => StatusApproval::Menunggu,
            ]);
            AuditLog::catat(null, 'agen.usulkan_tindakan', "Agen mengusulkan tindakan: {$this->run->kasus->judul}", $draf, ['run' => $this->run->id, 'tindakan' => array_column($data['tindakan'], 'kode')]);
        });
        $this->ringkasan = count($kode).' usulan, menunggu keputusan admin';

        return $this->hasil(['pesan' => 'Usulan tersimpan dan menunggu keputusan admin.']);
    }

    private function boleh(): array
    {
        return array_column(Tindakan::untuk($this->run->kasus->jenis), 'value');
    }
}

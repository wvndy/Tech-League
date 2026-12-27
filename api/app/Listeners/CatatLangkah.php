<?php

namespace App\Listeners;

use App\Ai\AgenBelanja;
use App\Ai\Tools\ToolJala;
use App\Enums\StatusLangkah;
use App\Models\AgentStep;
use Laravel\Ai\Events\InvokingTool;
use Laravel\Ai\Events\ToolFailed;
use Laravel\Ai\Events\ToolInvoked;

/** Menulis agent_steps tepat saat tool dijalankan, jadi layar 12 hanya menampilkan yang benar-benar terjadi. */
class CatatLangkah
{
    public function mulai(InvokingTool $e): void
    {
        if (! $e->agent instanceof AgenBelanja || ! $e->tool instanceof ToolJala) {
            return;
        }
        $e->tool->ringkasan = null;
        $e->tool->perhatian = false;
        $e->agent->run->langkah()->create([
            'panggilan_id' => $e->toolInvocationId,
            'tool' => $e->tool->name(),
            'argumen' => $e->arguments,
            'status' => StatusLangkah::Berjalan,
        ]);
        $e->agent->run->touch();
    }

    public function selesai(ToolInvoked $e): void
    {
        if ($e->tool instanceof ToolJala) {
            // Tanpa ringkasan berarti masukan dari model tidak lolos validasi.
            $this->tutup($e->toolInvocationId, $e->tool->ringkasan ?? 'Permintaan agen belum lengkap, diulang', match (true) {
                $e->tool->perhatian, $e->tool->ringkasan === null => StatusLangkah::Perhatian,
                default => StatusLangkah::Selesai,
            }, $e->time);
        }
    }

    public function gagal(ToolFailed $e): void
    {
        $this->tutup($e->toolInvocationId, 'Tidak bisa dijalankan', StatusLangkah::Gagal, $e->time);
    }

    private function tutup(string $panggilan, string $ringkasan, StatusLangkah $status, float $ms): void
    {
        AgentStep::where('panggilan_id', $panggilan)->update([
            'ringkasan' => mb_substr($ringkasan, 0, 500),
            'status' => $status,
            'durasi_ms' => (int) round($ms),
        ]);
    }

    public function subscribe(): array
    {
        return [
            InvokingTool::class => 'mulai',
            ToolInvoked::class => 'selesai',
            ToolFailed::class => 'gagal',
        ];
    }
}

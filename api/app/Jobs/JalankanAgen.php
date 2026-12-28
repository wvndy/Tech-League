<?php

namespace App\Jobs;

use App\Ai\AgenJala;
use App\Ai\Tools\TanyaPengguna;
use App\Enums\JenisRun;
use App\Enums\StatusRun;
use App\Exceptions\AgenGagal;
use App\Models\AgentRun;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Str;
use Laravel\Ai\Approvals\Decision;
use Laravel\Ai\Exceptions\FailoverableException;
use Laravel\Ai\Exceptions\InvalidApiKeyException;
use Laravel\Ai\Responses\AgentResponse;
use Throwable;

/** Menjalankan agen dari awal, atau melanjutkannya setelah pengguna menjawab. */
class JalankanAgen implements ShouldQueue
{
    use Queueable;

    public int $tries = 1;

    public function __construct(public AgentRun $run) {}

    public function handle(): void
    {
        if ($this->run->status !== StatusRun::Berjalan) {
            return;
        }
        // Daftar temuan hanya milik giliran ini.
        $this->run->update(['temuan' => null]);
        $this->run->touch();
        $mulai = microtime(true);
        try {
            $hasil = $this->akhir($this->jalankan());
        } catch (Throwable $e) {
            $hasil = ['status' => StatusRun::Gagal, 'alasan_gagal' => $this->alasan($e)];
        }
        $hasil['durasi_ms'] = $this->run->durasi_ms + (int) round((microtime(true) - $mulai) * 1000);

        $this->run->forceFill($hasil);
        // Run yang sudah ditutup karena macet tidak dihidupkan lagi.
        AgentRun::whereKey($this->run->id)->where('status', StatusRun::Berjalan)->update($this->run->getDirty());
    }

    public function failed(): void
    {
        AgentRun::whereKey($this->run->id)->where('status', StatusRun::Berjalan)
            ->update(['status' => StatusRun::Gagal, 'alasan_gagal' => 'Agen berhenti mendadak. Coba lagi.']);
    }

    private function jalankan(): AgentResponse
    {
        if (blank(config('ai.providers.gemini.key'))) {
            throw new AgenGagal('Layanan AI belum diaktifkan di server.');
        }

        $run = $this->run;
        $agen = AgenJala::untuk($run)->continueOrStart($run->conversation_id, $run->user);
        $terakhir = collect($run->riwayat)->last();

        return $agen->prompt(match (true) {
            // Pertanyaan lewat tool: tool-nya dijalankan sekarang dan mengembalikan jawaban pengguna.
            $terakhir && $terakhir['lewat_tool'] => Decision::approveAll(),
            $terakhir !== null => AgenJala::samarkan($terakhir['jawaban']),
            default => $agen->perintah(),
        }, provider: 'gemini', model: config('ai.model.agen'));
    }

    private function akhir(AgentResponse $jawab): array
    {
        $tanya = $jawab->pendingApprovals->flatMap(fn ($p) => $p->arguments['pertanyaan'] ?? [])
            ->filter(fn ($t) => is_array($t) && is_string($t['teks'] ?? null))
            ->map(fn (array $t) => [
                'teks' => Str::limit($t['teks'], 300),
                'topik' => in_array($t['topik'] ?? null, TanyaPengguna::TOPIK, true) ? $t['topik'] : 'lainnya',
                'pilihan' => collect($t['pilihan'] ?? [])->filter(fn ($p) => is_string($p) && filled($p))->map(fn ($p) => Str::limit($p, 80))->take(4)->values()->all(),
            ])->take(4)->values()->all();
        $teks = trim($jawab->text);

        return ['conversation_id' => $jawab->conversationId ?? $this->run->conversation_id] + match (true) {
            $this->run->punyaDraf() => ['status' => StatusRun::MenungguPersetujuan, 'pertanyaan' => null],
            // Admin tidak ditanya balik: tanpa usulan berarti pemeriksaannya belum berhasil.
            $this->run->jenis === JenisRun::Kasus => throw new AgenGagal('Agen belum bisa menyimpulkan kasus ini. Coba periksa lagi.'),
            $jawab->hasPendingApprovals() => [
                'status' => StatusRun::ButuhJawaban,
                'pertanyaan' => ['lewat_tool' => true, 'daftar' => $tanya ?: [['teks' => 'Bisa jelaskan kebutuhanmu lebih rinci?', 'topik' => 'lainnya', 'pilihan' => []]]],
            ],
            $teks !== '' => $this->menunggu($teks),
            // Batas langkah tercapai setelah barang ditemukan.
            (bool) $this->run->temuan => $this->menunggu('Ini yang kutemukan. Tambahkan ke keranjang dari daftar di bawah, atau tulis jumlah dan harinya.'),
            default => throw new AgenGagal('Agen tidak memberi jawaban. Coba tulis ulang kebutuhanmu.'),
        };
    }

    private function menunggu(string $teks): array
    {
        return [
            'status' => StatusRun::ButuhJawaban,
            'jawaban_agen' => $teks,
            'pertanyaan' => ['lewat_tool' => false, 'daftar' => [['teks' => Str::limit($teks, 1000), 'topik' => 'lainnya', 'pilihan' => []]]],
        ];
    }

    private function alasan(Throwable $e): string
    {
        if ($e instanceof AgenGagal) {
            return $e->getMessage();
        }
        report($e);

        return match (true) {
            $e instanceof InvalidApiKeyException => 'Kunci layanan AI di server tidak sah.',
            $e instanceof FailoverableException => 'Layanan AI sedang sibuk atau tidak terhubung. Coba lagi sebentar.',
            default => 'Agen mengalami gangguan. Coba lagi.',
        };
    }
}

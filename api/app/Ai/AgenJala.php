<?php

namespace App\Ai;

use App\Ai\Tools\ToolJala;
use App\Enums\JenisRun;
use App\Models\AgentRun;
use Laravel\Ai\Concerns\RemembersConversations;
use Laravel\Ai\Contracts\Agent;
use Laravel\Ai\Contracts\Conversational;
use Laravel\Ai\Contracts\HasMiddleware;
use Laravel\Ai\Contracts\HasTools;
use Laravel\Ai\Promptable;

/** Dasar semua agen JALA: tool, batas, dan percakapan yang sama. Model yang memilih tool, server yang memeriksa hasilnya. */
abstract class AgenJala implements Agent, Conversational, HasMiddleware, HasTools
{
    use Promptable, RemembersConversations;

    public function __construct(public AgentRun $run) {}

    /** @return list<class-string<ToolJala>> */
    abstract protected function daftarTool(): array;

    public static function untuk(AgentRun $run): self
    {
        return match ($run->jenis) {
            JenisRun::Penawaran => new AgenPenawaran($run),
            JenisRun::Listing => new AgenListing($run),
            JenisRun::Kasus => new AgenKasus($run),
            default => new AgenBelanja($run),
        };
    }

    /** Pesan pertama untuk model. */
    public function perintah(): string
    {
        return self::samarkan($this->run->masukan);
    }

    public function tools(): iterable
    {
        return array_map(fn (string $tool) => new $tool($this->run), $this->daftarTool());
    }

    public function middleware(): array
    {
        return [new JagaBatas($this->run)];
    }

    /** Satu lebih banyak dari batas, supaya tool dari panggilan terakhir tetap dijalankan. JagaBatas yang menghentikan. */
    public function maxSteps(): int
    {
        return config('ai.batas.panggilan') + 1;
    }

    /** Nomor HP dan email yang ikut terketik tidak dikirim ke Gemini. */
    public static function samarkan(string $teks): string
    {
        return preg_replace(
            ['/[^\s@]+@[^\s@]+\.[^\s@]+/u', '/(?<!\d)(?:\+?62|0)[\s-]?8(?:[\s-]?\d){7,11}(?!\d)/'],
            ['[email]', '[nomor HP]'],
            $teks,
        );
    }
}

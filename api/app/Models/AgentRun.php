<?php

namespace App\Models;

use App\Enums\JenisRun;
use App\Enums\StatusApproval;
use App\Enums\StatusRun;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class AgentRun extends Model
{
    use HasUuids;

    /** Run tanpa kabar selama ini dianggap macet, misalnya karena pekerja antrean mati. */
    private const MACET_DETIK = 120;

    protected $table = 'agent_runs';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'jenis' => JenisRun::class,
            'status' => StatusRun::class,
            'pertanyaan' => 'array',
            'riwayat' => 'array',
            'temuan' => 'array',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class);
    }

    public function kasus(): BelongsTo
    {
        return $this->belongsTo(Kasus::class);
    }

    public function langkah(): HasMany
    {
        return $this->hasMany(AgentStep::class, 'agent_run_id');
    }

    public function approvals(): HasMany
    {
        return $this->hasMany(Approval::class, 'agent_run_id');
    }

    public static function tutupYangMacet(int $userId): void
    {
        self::where('user_id', $userId)
            ->where('status', StatusRun::Berjalan)
            ->where('updated_at', '<', now()->subSeconds(self::MACET_DETIK))
            ->update(['status' => StatusRun::Gagal, 'alasan_gagal' => 'Agen tidak merespons. Coba lagi.']);
    }

    public function punyaDraf(): bool
    {
        return $this->approvals()->where('status', StatusApproval::Menunggu)->exists();
    }
}

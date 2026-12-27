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

    protected $table = 'agent_runs';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'jenis' => JenisRun::class,
            'status' => StatusRun::class,
            'pertanyaan' => 'array',
            'riwayat' => 'array',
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

    public function langkah(): HasMany
    {
        return $this->hasMany(AgentStep::class, 'agent_run_id');
    }

    public function approvals(): HasMany
    {
        return $this->hasMany(Approval::class, 'agent_run_id');
    }

    public function punyaDraf(): bool
    {
        return $this->approvals()->where('status', StatusApproval::Menunggu)->exists();
    }
}

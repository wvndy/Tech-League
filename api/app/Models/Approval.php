<?php

namespace App\Models;

use App\Enums\StatusApproval;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Approval extends Model
{
    use HasUuids;

    protected $table = 'approvals';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'payload' => 'array',
            'status' => StatusApproval::class,
            'diputus_pada' => 'datetime',
        ];
    }

    public function run(): BelongsTo
    {
        return $this->belongsTo(AgentRun::class, 'agent_run_id');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function pemutus(): BelongsTo
    {
        return $this->belongsTo(User::class, 'pemutus_id');
    }

    public function pesanan(): HasOne
    {
        return $this->hasOne(Pesanan::class);
    }
}

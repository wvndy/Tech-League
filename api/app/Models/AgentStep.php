<?php

namespace App\Models;

use App\Enums\StatusLangkah;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AgentStep extends Model
{
    protected $table = 'agent_steps';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'argumen' => 'array',
            'status' => StatusLangkah::class,
        ];
    }

    public function run(): BelongsTo
    {
        return $this->belongsTo(AgentRun::class, 'agent_run_id');
    }
}

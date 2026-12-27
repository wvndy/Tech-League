<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class KodeOtp extends Model
{
    use HasUuids;

    protected $table = 'kode_otp';

    protected $guarded = [];

    protected function casts(): array
    {
        return ['kode' => 'hashed', 'kedaluwarsa_pada' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}

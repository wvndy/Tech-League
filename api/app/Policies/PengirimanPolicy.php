<?php

namespace App\Policies;

use App\Models\Pengiriman;
use App\Models\User;

class PengirimanPolicy
{
    /** Penjual hanya melihat dan mengirim bagiannya sendiri. */
    public function update(User $user, Pengiriman $pengiriman): bool
    {
        return $user->peran->penjual() && $pengiriman->penjual->user_id === $user->id;
    }
}

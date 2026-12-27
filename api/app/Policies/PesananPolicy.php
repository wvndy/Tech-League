<?php

namespace App\Policies;

use App\Enums\Peran;
use App\Models\Pesanan;
use App\Models\User;

class PesananPolicy
{
    /** Pembelinya, penjual yang barangnya ada di pesanan, atau admin. */
    public function view(User $user, Pesanan $pesanan): bool
    {
        return $pesanan->user_id === $user->id
            || $user->peran === Peran::Admin
            || $pesanan->item()->whereRelation('penjual', 'user_id', $user->id)->exists();
    }

    /** Membayar dan mengonfirmasi hanya oleh pembelinya. */
    public function update(User $user, Pesanan $pesanan): bool
    {
        return $pesanan->user_id === $user->id;
    }
}

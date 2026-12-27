<?php

namespace App\Policies;

use App\Models\Penawaran;
use App\Models\User;

class PenawaranPolicy
{
    /** Membatalkan atau menanggapi tawar balik: hanya pembelinya. */
    public function update(User $user, Penawaran $penawaran): bool
    {
        return $penawaran->pembeli_id === $user->id;
    }

    /** Menjawab: hanya pemilik produknya. */
    public function jawab(User $user, Penawaran $penawaran): bool
    {
        return $user->can('update', $penawaran->produk);
    }
}

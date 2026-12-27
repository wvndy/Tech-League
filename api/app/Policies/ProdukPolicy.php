<?php

namespace App\Policies;

use App\Models\Produk;
use App\Models\User;

class ProdukPolicy
{
    public function create(User $user): bool
    {
        return $user->peran->penjual();
    }

    public function update(User $user, Produk $produk): bool
    {
        return $user->peran->penjual() && $produk->penjual->user_id === $user->id;
    }
}

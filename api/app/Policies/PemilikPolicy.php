<?php

namespace App\Policies;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;

/** Dasar untuk data pribadi: hanya pemiliknya yang boleh melihat dan memutuskan, termasuk dari admin. */
abstract class PemilikPolicy
{
    public function view(User $user, Model $data): bool
    {
        return $data->user_id === $user->id;
    }

    public function update(User $user, Model $data): bool
    {
        return $data->user_id === $user->id;
    }
}

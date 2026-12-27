<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;
use Illuminate\View\View;

/** Halaman web yang dibuka dari tautan email lupa sandi. */
class AturSandiController extends Controller
{
    public function form(Request $request, string $token): View
    {
        return view('sandi.atur', ['token' => $token, 'email' => $request->query('email')]);
    }

    public function simpan(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'token' => ['required', 'string'],
            'email' => ['required', 'email'],
            'password' => ['required', 'string', 'min:8', 'max:72', 'confirmed'],
        ]);

        $hasil = Password::reset($data, function (User $user, string $sandi) {
            $user->forceFill(['password' => $sandi, 'remember_token' => Str::random(60)])->save();
            $user->tokens()->delete();
        });

        return $hasil === Password::PasswordReset
            ? back()->with('sukses', 'Kata sandi sudah diganti. Silakan masuk lewat aplikasi JALA.')
            : back()->withErrors(['email' => 'Tautan tidak berlaku lagi. Minta tautan baru dari aplikasi.']);
    }
}

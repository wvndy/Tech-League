<?php

namespace App\Http\Controllers\Api;

use App\Enums\Peran;
use App\Http\Controllers\Controller;
use App\Mail\KodeVerifikasi;
use App\Models\AuditLog;
use App\Models\KodeOtp;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Throwable;

class AkunController extends Controller
{
    private const BATAS_SALAH = 5;

    public function daftar(Request $request): JsonResponse
    {
        $request->merge(['no_hp' => User::rapikanHp((string) $request->input('no_hp'))]);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'no_hp' => ['required', 'digits_between:10,15', 'unique:users,no_hp'],
            'password' => ['required', 'string', 'min:8', 'max:72'],
            'peran' => ['required', Rule::enum(Peran::class)->only(Peran::bolehDaftar())],
        ]);

        $user = DB::transaction(function () use ($data) {
            $user = new User(Arr::except($data, 'peran'));
            $user->peran = Peran::from($data['peran']);
            $user->save();

            if ($user->peran->penjual()) {
                $user->penjual()->create(['nama' => $user->name, 'lokasi' => 'Batam']);
            }

            return $user;
        });

        return response()->json($this->kirimOtp($user), 201);
    }

    public function kirimUlangOtp(Request $request): JsonResponse
    {
        $data = $request->validate(['verifikasi_id' => ['required', 'uuid']]);
        $user = KodeOtp::findOrFail($data['verifikasi_id'])->user;

        // Satu email per menit, supaya kotak masuk orang tidak bisa dibanjiri.
        $kunci = 'otp-ulang:'.$user->id;
        if (RateLimiter::tooManyAttempts($kunci, 1)) {
            abort(429, 'Tunggu '.RateLimiter::availableIn($kunci).' detik sebelum meminta kode lagi.');
        }
        RateLimiter::hit($kunci, 60);

        return response()->json($this->kirimOtp($user));
    }

    public function verifikasiOtp(Request $request): JsonResponse
    {
        $data = $request->validate([
            'verifikasi_id' => ['required', 'uuid'],
            'kode' => ['required', 'digits:6'],
        ]);

        $user = DB::transaction(function () use ($data) {
            $otp = KodeOtp::lockForUpdate()->find($data['verifikasi_id']);

            if (! $otp || $otp->kedaluwarsa_pada->isPast() || $otp->percobaan >= self::BATAS_SALAH) {
                return null;
            }

            if (! Hash::check($data['kode'], $otp->kode)) {
                $otp->increment('percobaan');

                return null;
            }

            $otp->user->forceFill(['hp_terverifikasi_pada' => now()])->save();
            $otp->user->hasMany(KodeOtp::class)->delete();

            return $otp->user;
        });

        if (! $user) {
            throw ValidationException::withMessages(['kode' => 'Kode salah atau sudah tidak berlaku.']);
        }

        return response()->json($this->sesi($user));
    }

    public function masuk(Request $request): JsonResponse
    {
        $data = $request->validate([
            'login' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'max:72'],
        ]);

        $login = str_contains($data['login'], '@') ? mb_strtolower(trim($data['login'])) : User::rapikanHp($data['login']);
        $kunci = 'masuk:'.sha1($login).'|'.$request->ip();

        // Hanya percobaan gagal yang dihitung, supaya akun demo bisa dipakai bersama.
        if (RateLimiter::tooManyAttempts($kunci, self::BATAS_SALAH)) {
            abort(429, 'Terlalu banyak percobaan. Coba lagi dalam '.RateLimiter::availableIn($kunci).' detik.');
        }

        $user = User::where(str_contains($login, '@') ? 'email' : 'no_hp', $login)->first();

        // Admin hanya masuk lewat email. Lewat nomor HP dijawab sama seperti sandi salah.
        $adminPakaiHp = $user?->peran === Peran::Admin && ! str_contains($login, '@');

        if (! $user || ! Hash::check($data['password'], $user->password) || $adminPakaiHp) {
            RateLimiter::hit($kunci);
            throw ValidationException::withMessages(['login' => 'Email, nomor HP, atau kata sandi salah.']);
        }

        RateLimiter::clear($kunci);

        if (! $user->hp_terverifikasi_pada) {
            return response()->json(['message' => 'Akunmu belum diverifikasi.', ...$this->kirimOtp($user)], 403);
        }

        return response()->json($this->sesi($user));
    }

    public function saya(Request $request): JsonResponse
    {
        return response()->json(['user' => $this->profil($request->user())]);
    }

    public function keluar(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => 'Kamu sudah keluar.']);
    }

    public function lupaSandi(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => ['required', 'email', 'max:255']]);

        // Akun admin cuma satu dan tidak bisa diatur ulang lewat email. Sandinya hanya diganti dari server.
        $data['peran'] = fn ($q) => $q->where('peran', '!=', Peran::Admin);
        // Dikirim setelah jawaban keluar, supaya lama jawabannya tidak membocorkan email yang terdaftar.
        defer(fn () => Password::sendResetLink($data));

        // Jawaban selalu sama, supaya orang lain tidak bisa menebak email yang terdaftar.
        return response()->json(['message' => 'Jika email itu terdaftar, tautan sudah dikirim. Berlaku 30 menit.']);
    }

    /**
     * Kode dikirim ke email pendaftar. Kolom hp_terverifikasi_pada dipakai sebagai
     * tanda akun terverifikasi. Kode lama baru dibuang setelah email baru terkirim.
     */
    private function kirimOtp(User $user): array
    {
        $kode = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $lama = $user->hasMany(KodeOtp::class)->pluck('id');
        $otp = $user->hasMany(KodeOtp::class)->create(['kode' => $kode, 'kedaluwarsa_pada' => now()->addMinutes(10)]);

        try {
            Mail::to($user->email)->send(new KodeVerifikasi($user->name, $kode));
        } catch (Throwable $e) {
            report($e);
            $otp->delete();
            abort(503, 'Email kode belum bisa dikirim. Coba masuk lagi sebentar lagi untuk meminta kode baru.');
        }

        KodeOtp::whereKey($lama)->delete();
        [$depan, $domain] = explode('@', $user->email, 2);

        return ['verifikasi_id' => $otp->id, 'email' => mb_substr($depan, 0, 2).'•••@'.$domain];
    }

    private function sesi(User $user): array
    {
        AuditLog::catat($user, 'masuk', "{$user->name} masuk", $user);

        return ['token' => $user->createToken('aplikasi')->plainTextToken, 'user' => $this->profil($user)];
    }

    private function profil(User $user): array
    {
        return [
            'id' => $user->id,
            'nama' => $user->name,
            'email' => $user->email,
            'no_hp' => $user->no_hp,
            'peran' => $user->peran->value,
            'is_demo' => $user->is_demo,
            'terverifikasi' => $user->hp_terverifikasi_pada !== null,
            'ongkir' => $user->peran->penjual() ? $user->penjual()->value('ongkir') : null,
        ];
    }
}

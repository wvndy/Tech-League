<?php

namespace App\Providers;

use App\Listeners\CatatLangkah;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        Model::shouldBeStrict(! $this->app->isProduction());

        Event::subscribe(CatatLangkah::class);

        RateLimiter::for('akun', fn (Request $request) => Limit::perMinute(10)->by($request->path().'|'.$request->ip()));

        ResetPassword::toMailUsing(fn ($user, string $token) => (new MailMessage)
            ->subject('Atur ulang sandi JALA')
            ->greeting("Halo {$user->name},")
            ->line('Ada permintaan untuk mengatur ulang kata sandi akun JALA kamu.')
            ->action('Atur ulang sandi', route('password.reset', ['token' => $token, 'email' => $user->email]))
            ->line('Tautan berlaku 30 menit. Abaikan email ini jika kamu tidak memintanya.')
            ->salutation('Tim JALA'));
    }
}

<?php

namespace Tests\Feature;

use App\Enums\Peran;
use App\Mail\KodeVerifikasi;
use App\Models\KodeOtp;
use App\Models\User;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Password;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

class AkunTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Mail::fake();
    }

    /** Kode pada email terakhir yang dikirim. */
    private function kode(): string
    {
        return Mail::sent(KodeVerifikasi::class)->last()->kode;
    }

    private function data(array $ubah = []): array
    {
        return [...['name' => 'Bu Rahma', 'email' => 'rahma@jala.test', 'no_hp' => '+62 812-0000-9999', 'password' => 'rahasia123', 'peran' => 'petani'], ...$ubah];
    }

    public function test_daftar_lalu_verifikasi_otp_memberi_token(): void
    {
        $daftar = $this->postJson('/api/daftar', $this->data())->assertCreated()
            ->assertJsonMissingPath('kode_demo')->assertJsonPath('email', 'ra•••@jala.test')->json();
        Mail::assertSent(KodeVerifikasi::class, fn (KodeVerifikasi $m) => $m->hasTo('rahma@jala.test'));
        $this->assertNull(User::sole()->hp_terverifikasi_pada);
        $this->assertSame('081200009999', User::sole()->no_hp);

        $token = $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $this->kode()])
            ->assertOk()->assertJsonPath('user.peran', 'petani')->json('token');

        $this->withToken($token)->getJson('/api/saya')->assertOk()->assertJsonPath('user.terverifikasi', true);
        $this->assertDatabaseHas('penjual', ['nama' => 'Bu Rahma']);
        $this->assertDatabaseCount('kode_otp', 0);
    }

    public function test_kode_otp_terkunci_setelah_lima_kali_salah(): void
    {
        $daftar = $this->postJson('/api/daftar', $this->data())->json();
        $salah = $this->kode() === '000000' ? '111111' : '000000';

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $salah])->assertUnprocessable();
        }

        $this->assertSame(5, KodeOtp::sole()->percobaan);
        $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $this->kode()])->assertUnprocessable();
    }

    public function test_kode_otp_kedaluwarsa_ditolak(): void
    {
        $daftar = $this->postJson('/api/daftar', $this->data())->json();
        $this->travel(11)->minutes();

        $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $this->kode()])
            ->assertUnprocessable()->assertJsonValidationErrorFor('kode');
    }

    public function test_tidak_bisa_daftar_sebagai_admin(): void
    {
        $this->postJson('/api/daftar', $this->data(['peran' => 'admin']))->assertUnprocessable()->assertJsonValidationErrorFor('peran');
        $this->assertDatabaseCount('users', 0);
    }

    #[DataProvider('akunDemo')]
    public function test_akun_demo_bisa_masuk(string $email, string $hp, string $peran): void
    {
        $this->seed();

        $this->postJson('/api/masuk', ['login' => $email, 'password' => 'contoh1234'])->assertOk()->assertJsonPath('user.peran', $peran)->assertJsonPath('user.is_demo', true);
        // Admin hanya masuk lewat email.
        $lewatHp = $this->postJson('/api/masuk', ['login' => $hp, 'password' => 'contoh1234']);
        $peran === 'admin' ? $lewatHp->assertUnprocessable() : $lewatHp->assertOk()->assertJsonPath('user.peran', $peran);
    }

    public static function akunDemo(): array
    {
        return [
            'pembeli' => ['pembeli@jala.test', '0812 0000 0001', 'pembeli'],
            'petani' => ['petani@jala.test', '+62 812 0000 0002', 'petani'],
            'nelayan' => ['nelayan@jala.test', '62812-0000-0003', 'nelayan'],
            'koperasi' => ['koperasi@jala.test', '81200000004', 'koperasi'],
            'admin' => ['admin@jala.test', '081200000005', 'admin'],
        ];
    }

    public function test_sandi_salah_dibatasi_lima_kali(): void
    {
        $user = User::factory()->create();

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/masuk', ['login' => $user->email, 'password' => 'salah-sekali'])->assertUnprocessable();
        }

        $this->postJson('/api/masuk', ['login' => $user->email, 'password' => 'password'])->assertTooManyRequests();
    }

    public function test_akun_belum_verifikasi_diarahkan_ke_otp(): void
    {
        $user = User::factory()->unverified()->create();

        $this->postJson('/api/masuk', ['login' => $user->email, 'password' => 'password'])
            ->assertForbidden()->assertJsonStructure(['verifikasi_id', 'email'])->assertJsonMissingPath('token')->assertJsonMissingPath('kode_demo');
        Mail::assertSentCount(1);
    }

    public function test_kirim_ulang_dibatasi_satu_per_menit_dan_kode_lama_diganti(): void
    {
        $daftar = $this->postJson('/api/daftar', $this->data())->json();
        $baru = $this->postJson('/api/otp/kirim-ulang', ['verifikasi_id' => $daftar['verifikasi_id']])->assertOk()->json();

        $this->assertDatabaseCount('kode_otp', 1);
        $this->postJson('/api/otp/kirim-ulang', ['verifikasi_id' => $baru['verifikasi_id']])->assertTooManyRequests();
        Mail::assertSentCount(2);
    }

    public function test_email_gagal_terkirim_dijawab_503_tanpa_menyisakan_kode(): void
    {
        Mail::shouldReceive('to->send')->andThrow(new RuntimeException('smtp mati'));

        $this->postJson('/api/daftar', $this->data())->assertServiceUnavailable();
        $this->assertDatabaseCount('kode_otp', 0);
    }

    public function test_email_kode_memuat_kode_tanpa_tautan_dari_nama(): void
    {
        $email = new KodeVerifikasi('Bu Rahma http://jahat.test', '482913');

        $email->assertSeeInHtml('482913');
        $email->assertSeeInText('482913');
        $email->assertDontSeeInHtml('jahat.test');
    }

    public function test_keluar_mematikan_token(): void
    {
        $token = User::factory()->create()->createToken('uji')->plainTextToken;

        $this->withToken($token)->postJson('/api/keluar')->assertOk();
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/saya')->assertUnauthorized();
    }

    public function test_tanpa_token_ditolak_walau_bukan_json(): void
    {
        $this->get('/api/saya')->assertUnauthorized();
    }

    public function test_lupa_sandi_tidak_membocorkan_email_terdaftar(): void
    {
        Notification::fake();
        $user = User::factory()->create();

        $ada = $this->postJson('/api/lupa-sandi', ['email' => $user->email])->assertOk()->json();
        $tidakAda = $this->postJson('/api/lupa-sandi', ['email' => 'tidakada@jala.test'])->assertOk()->json();

        $this->assertSame($ada, $tidakAda);
        Notification::assertSentToTimes($user, ResetPassword::class, 1);
    }

    public function test_admin_tidak_bisa_atur_ulang_sandi_lewat_email(): void
    {
        Notification::fake();
        $admin = User::factory()->create(['peran' => Peran::Admin]);
        $biasa = User::factory()->create();

        $jawabAdmin = $this->postJson('/api/lupa-sandi', ['email' => $admin->email])->assertOk()->json();
        $jawabBiasa = $this->postJson('/api/lupa-sandi', ['email' => $biasa->email])->assertOk()->json();

        $this->assertSame($jawabBiasa, $jawabAdmin, 'jawaban tidak membocorkan peran');
        Notification::assertNothingSentTo($admin);
        Notification::assertSentTo($biasa, ResetPassword::class);
    }

    public function test_sandi_baru_dari_tautan_mematikan_sesi_lama(): void
    {
        $user = User::factory()->create();
        $user->createToken('lama');
        $token = Password::createToken($user);

        $this->get("/atur-sandi/{$token}?email={$user->email}")->assertOk()->assertSee('Kata sandi baru');
        $this->post('/atur-sandi', ['token' => $token, 'email' => $user->email, 'password' => 'sandibaru123', 'password_confirmation' => 'sandibaru123'])->assertSessionHas('sukses');

        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->postJson('/api/masuk', ['login' => $user->email, 'password' => 'sandibaru123'])->assertOk();
    }
}

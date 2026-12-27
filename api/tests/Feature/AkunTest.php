<?php

namespace Tests\Feature;

use App\Models\KodeOtp;
use App\Models\User;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Password;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class AkunTest extends TestCase
{
    use RefreshDatabase;

    private function data(array $ubah = []): array
    {
        return [...['name' => 'Bu Rahma', 'email' => 'rahma@jala.test', 'no_hp' => '+62 812-0000-9999', 'password' => 'rahasia123', 'peran' => 'petani'], ...$ubah];
    }

    public function test_daftar_lalu_verifikasi_otp_memberi_token(): void
    {
        $daftar = $this->postJson('/api/daftar', $this->data())->assertCreated()->assertJsonPath('simulasi', true)->json();
        $this->assertNull(User::sole()->hp_terverifikasi_pada);
        $this->assertSame('081200009999', User::sole()->no_hp);

        $token = $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $daftar['kode_demo']])
            ->assertOk()->assertJsonPath('user.peran', 'petani')->json('token');

        $this->withToken($token)->getJson('/api/saya')->assertOk()->assertJsonPath('user.terverifikasi', true);
        $this->assertDatabaseHas('penjual', ['nama' => 'Bu Rahma']);
        $this->assertDatabaseCount('kode_otp', 0);
    }

    public function test_kode_otp_terkunci_setelah_lima_kali_salah(): void
    {
        $daftar = $this->postJson('/api/daftar', $this->data())->json();
        $salah = $daftar['kode_demo'] === '000000' ? '111111' : '000000';

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $salah])->assertUnprocessable();
        }

        $this->assertSame(5, KodeOtp::sole()->percobaan);
        $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $daftar['kode_demo']])->assertUnprocessable();
    }

    public function test_kode_otp_kedaluwarsa_ditolak(): void
    {
        $daftar = $this->postJson('/api/daftar', $this->data())->json();
        $this->travel(11)->minutes();

        $this->postJson('/api/otp/verifikasi', ['verifikasi_id' => $daftar['verifikasi_id'], 'kode' => $daftar['kode_demo']])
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
        $this->postJson('/api/masuk', ['login' => $hp, 'password' => 'contoh1234'])->assertOk()->assertJsonPath('user.peran', $peran);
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
            ->assertForbidden()->assertJsonStructure(['verifikasi_id', 'kode_demo'])->assertJsonMissingPath('token');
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

<?php

namespace Tests\Feature;

use App\Enums\JenisRun;
use App\Enums\Peran;
use App\Enums\StatusApproval;
use App\Enums\StatusPesanan;
use App\Enums\StatusRun;
use App\Models\AgentRun;
use App\Models\Approval;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class AksesTest extends TestCase
{
    use RefreshDatabase;

    private function akun(string $peran): User
    {
        return User::where('email', "{$peran}@jala.test")->firstOrFail();
    }

    public function test_middleware_peran_hanya_meloloskan_peran_yang_disebut(): void
    {
        Route::middleware(['auth:sanctum', 'peran:petani,nelayan'])->get('/api/uji-peran', fn () => 'ok');

        foreach (Peran::cases() as $peran) {
            $user = User::factory()->create(['peran' => $peran]);
            $boleh = in_array($peran, [Peran::Petani, Peran::Nelayan], true);
            $this->actingAs($user, 'sanctum')->getJson('/api/uji-peran')->assertStatus($boleh ? 200 : 403);
        }
    }

    public function test_draf_hanya_boleh_diputus_pemiliknya(): void
    {
        $this->seed();
        $pembeli = $this->akun('pembeli');
        $run = AgentRun::create(['user_id' => $pembeli->id, 'jenis' => JenisRun::Belanja, 'masukan' => 'uji', 'status' => StatusRun::MenungguPersetujuan]);
        $approval = Approval::create(['agent_run_id' => $run->id, 'user_id' => $pembeli->id, 'aksi' => 'buat_pesanan', 'payload' => [], 'status' => StatusApproval::Menunggu]);

        $this->assertTrue($pembeli->can('update', $approval));
        foreach (['petani', 'nelayan', 'koperasi', 'admin'] as $lain) {
            $this->assertFalse($this->akun($lain)->can('update', $approval), $lain);
            $this->assertFalse($this->akun($lain)->can('view', $run), $lain);
        }
    }

    public function test_produk_hanya_diubah_penjualnya(): void
    {
        $this->seed();
        $rawit = Produk::where('nama', 'Cabai Rawit')->firstOrFail();

        $this->assertTrue($this->akun('petani')->can('update', $rawit));
        $this->assertFalse($this->akun('nelayan')->can('update', $rawit));
        $this->assertFalse($this->akun('pembeli')->can('create', Produk::class));
    }

    public function test_pesanan_dilihat_pembeli_penjual_terkait_dan_admin(): void
    {
        $this->seed();
        $rawit = Produk::where('nama', 'Cabai Rawit')->firstOrFail();
        $pesanan = Pesanan::create(['kode' => 'JLA-UJI', 'user_id' => $this->akun('pembeli')->id, 'status' => StatusPesanan::Dibayar, 'subtotal' => 56000, 'total' => 56000, 'total_acuan' => 62000]);
        $pesanan->item()->create(['produk_id' => $rawit->id, 'penjual_id' => $rawit->penjual_id, 'nama' => 'Cabai Rawit', 'satuan' => 'kg', 'jumlah' => 1, 'harga' => 56000, 'harga_acuan' => 62000, 'subtotal' => 56000]);

        foreach (['pembeli' => true, 'petani' => true, 'admin' => true, 'nelayan' => false, 'koperasi' => false] as $peran => $boleh) {
            $this->assertSame($boleh, $this->akun($peran)->can('view', $pesanan), $peran);
        }
        $this->assertFalse($this->akun('petani')->can('update', $pesanan));
    }
}

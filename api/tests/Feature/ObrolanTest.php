<?php

namespace Tests\Feature;

use App\Models\Pemberitahuan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ObrolanTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
    }

    private function sebagai(string $siapa): User
    {
        $user = User::where('email', "{$siapa}@jala.test")->firstOrFail();
        $this->actingAs($user, 'sanctum');

        return $user;
    }

    public function test_pembeli_dan_penjual_saling_berkirim_pesan(): void
    {
        $penjual = Produk::where('nama', 'Cabai Rawit')->firstOrFail()->penjual;
        $this->sebagai('pembeli');

        $id = $this->postJson('/api/obrolan', ['penjual_id' => $penjual->id])->assertCreated()->json('id');
        $this->postJson('/api/obrolan', ['penjual_id' => $penjual->id])->assertJsonPath('id', $id);
        $this->getJson('/api/obrolan')->assertJsonCount(0, 'data'); // Belum ada pesan.
        $this->postJson("/api/obrolan/{$id}/pesan", ['isi' => 'Masih ada stok?'])->assertOk()->assertJsonPath('pesan.0.saya', true);
        $this->postJson("/api/obrolan/{$id}/pesan", ['isi' => 'Saya mau 2 kg.'])->assertOk();

        $this->actingAs($penjual->user, 'sanctum');
        $this->assertSame(1, Pemberitahuan::where('user_id', $penjual->user_id)->whereNull('dibaca_pada')->count());
        $this->getJson('/api/obrolan')->assertJsonPath('data.0.baru', 2)->assertJsonPath('data.0.nama', 'Warung Apip');
        $this->getJson("/api/obrolan/{$id}")->assertJsonCount(2, 'pesan')->assertJsonPath('pesan.0.saya', false);
        $this->getJson('/api/obrolan')->assertJsonPath('data.0.baru', 0);
    }

    public function test_orang_luar_tidak_bisa_membaca_dan_peran_dibatasi(): void
    {
        $penjual = Produk::where('nama', 'Cabai Rawit')->firstOrFail()->penjual;
        $this->sebagai('pembeli');
        $id = $this->postJson('/api/obrolan', ['penjual_id' => $penjual->id])->json('id');

        $this->sebagai('nelayan');
        $this->getJson("/api/obrolan/{$id}")->assertNotFound();
        $this->postJson("/api/obrolan/{$id}/pesan", ['isi' => 'Halo'])->assertNotFound();
        $this->postJson('/api/obrolan', ['penjual_id' => $penjual->id])->assertForbidden();

        $this->sebagai('admin');
        $this->postJson('/api/obrolan', ['admin' => true])->assertForbidden();
    }

    public function test_siapa_pun_bisa_menghubungi_admin(): void
    {
        $this->sebagai('petani');
        $id = $this->postJson('/api/obrolan', ['admin' => true])->assertCreated()->json('id');
        $this->postJson("/api/obrolan/{$id}/pesan", ['isi' => 'Butuh bantuan'])->assertJsonPath('nama', 'Admin JALA');

        $admin = $this->sebagai('admin');
        $this->assertSame(1, Pemberitahuan::where('user_id', $admin->id)->count());
        $this->getJson("/api/obrolan/{$id}")->assertOk()->assertJsonCount(1, 'pesan');
    }
}

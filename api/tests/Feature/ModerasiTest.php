<?php

namespace Tests\Feature;

use App\Models\Obrolan;
use App\Models\Pemberitahuan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ModerasiTest extends TestCase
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

    public function test_listing_dilaporkan_lalu_disembunyikan(): void
    {
        $rawit = Produk::where('nama', 'Cabai Rawit')->firstOrFail();
        $isi = ['jenis' => 'produk', 'id' => $rawit->id, 'alasan' => 'Harga menyesatkan'];
        $this->sebagai('pembeli');
        $this->postJson('/api/lapor-konten', $isi)->assertCreated();
        $this->postJson('/api/lapor-konten', $isi)->assertCreated(); // Ketukan kedua tidak menambah laporan.
        $this->postJson('/api/lapor-konten', [...$isi, 'alasan' => 'Sembarang'])->assertUnprocessable();
        $this->getJson('/api/admin/moderasi')->assertForbidden();

        $admin = $this->sebagai('admin');
        $this->assertSame(1, Pemberitahuan::where('user_id', $admin->id)->count());
        $this->getJson('/api/admin/moderasi')
            ->assertJsonCount(1, 'produk')
            ->assertJsonPath('produk.0.pelapor', 1)
            ->assertJsonPath('produk.0.isi', "Cabai Rawit, {$rawit->penjual->nama}");

        $putus = ['jenis' => 'produk', 'id' => $rawit->id, 'keputusan' => 'sembunyikan'];
        $this->postJson('/api/admin/moderasi', $putus)->assertOk()->assertJsonCount(0, 'produk');
        $this->postJson('/api/admin/moderasi', $putus)->assertStatus(409);
        $this->assertFalse($rawit->refresh()->aktif);
        $this->assertSame(1, Pemberitahuan::where('user_id', $rawit->penjual->user_id)->count());
    }

    public function test_pesan_chat_hanya_bisa_dilaporkan_peserta_lain(): void
    {
        $penjual = Produk::where('nama', 'Cabai Rawit')->firstOrFail()->penjual;
        $pembeli = $this->sebagai('pembeli');
        $obrolan = Obrolan::create(['pengguna_id' => $pembeli->id, 'lawan_id' => $penjual->user_id]);
        $pesan = $obrolan->pesan()->create(['user_id' => $penjual->user_id, 'isi' => 'Bayar di luar saja']);
        $isi = ['jenis' => 'chat', 'id' => $pesan->id, 'alasan' => 'Mengajak bayar di luar JALA'];

        $this->sebagai('nelayan');
        $this->postJson('/api/lapor-konten', $isi)->assertNotFound();
        $this->sebagai('pembeli');
        $this->postJson('/api/lapor-konten', $isi)->assertCreated();

        $this->sebagai('admin');
        $this->postJson('/api/admin/moderasi', ['jenis' => 'chat', 'id' => $pesan->id, 'keputusan' => 'sembunyikan'])->assertOk();
        $this->sebagai('pembeli');
        $this->getJson("/api/obrolan/{$obrolan->id}")->assertJsonPath('pesan.0.isi', 'Pesan disembunyikan admin');
    }
}

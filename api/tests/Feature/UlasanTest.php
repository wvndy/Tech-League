<?php

namespace Tests\Feature;

use App\Enums\StatusPesanan;
use App\Models\Pemberitahuan;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\Ulasan;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class UlasanTest extends TestCase
{
    use RefreshDatabase;

    private Produk $rawit;

    private Pesanan $pesanan;

    private int $item;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
        $pembeli = User::where('email', 'pembeli@jala.test')->firstOrFail();
        $this->actingAs($pembeli, 'sanctum');
        $this->rawit = Produk::where('nama', 'Cabai Rawit')->firstOrFail();
        $this->pesanan = Pesanan::create(['kode' => 'JLA-UJI', 'user_id' => $pembeli->id, 'status' => StatusPesanan::Selesai, 'kurir' => 'penjual', 'kirim_mulai' => now(), 'kirim_selesai' => now()->addHours(2), 'subtotal' => 112000, 'total' => 124000, 'total_acuan' => 124000]);
        $this->item = $this->pesanan->item()->create(['produk_id' => $this->rawit->id, 'penjual_id' => $this->rawit->penjual_id, 'nama' => $this->rawit->nama, 'satuan' => 'kg', 'jumlah' => 2, 'harga' => 56000, 'harga_acuan' => 62000, 'subtotal' => 112000])->id;
    }

    private function ulas(array $ubah = [])
    {
        return $this->postJson("/api/pesanan/{$this->pesanan->id}/ulasan", ['item_id' => $this->item, 'bintang' => 4, 'label' => ['Segar'], 'isi' => 'Bagus', ...$ubah]);
    }

    public function test_ulasan_mengubah_rating_dan_tampil_di_toko(): void
    {
        $this->getJson("/api/produk/{$this->rawit->id}")->assertJsonPath('data.rating', null)->assertJsonPath('data.jumlah_ulasan', 0);

        $this->ulas()->assertOk()->assertJsonPath('data.item.0.bintang', 4);

        $this->getJson("/api/produk/{$this->rawit->id}")->assertJsonPath('data.rating', 4)->assertJsonPath('data.jumlah_ulasan', 1);
        $this->getJson("/api/penjual/{$this->rawit->penjual_id}")
            ->assertJsonPath('penjual.jumlah_ulasan', 1)
            ->assertJsonPath('penjual.jumlah_terjual', 1)
            ->assertJsonPath('ulasan.0.label', 'Segar')
            ->assertJsonPath('ulasan.0.isi', 'Bagus');
        $this->assertSame(1, Pemberitahuan::where('user_id', $this->rawit->penjual->user_id)->count());
    }

    public function test_hanya_sekali_dan_hanya_setelah_diterima(): void
    {
        $this->ulas(['bintang' => 6])->assertUnprocessable();
        $this->ulas(['label' => ['Murah banget']])->assertUnprocessable();
        $this->ulas()->assertOk();
        $this->ulas(['bintang' => 1])->assertStatus(409);
        $this->assertSame(4, Ulasan::sole()->bintang);

        $this->pesanan->update(['status' => StatusPesanan::Tiba]);
        Ulasan::query()->delete();
        $this->ulas()->assertStatus(409);
    }

    public function test_pesanan_orang_lain_ditolak(): void
    {
        $this->actingAs(User::factory()->create(), 'sanctum');
        $this->ulas()->assertForbidden();
    }
}

<?php

namespace Tests\Feature;

use App\Enums\StatusPesanan;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

/** Statistik penjual, transaksi, harga acuan, dan laporan admin dihitung dari pesanan nyata. */
class RingkasanTest extends TestCase
{
    use RefreshDatabase;

    private Produk $rawit;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-12-28 10:00');
        $this->seed();
        Pesanan::query()->delete();
        $this->rawit = Produk::where('nama', 'Cabai Rawit')->firstOrFail();
        $this->pesanan(StatusPesanan::Selesai, 'JLA-A', 2);
        $this->pesanan(StatusPesanan::Tiba, 'JLA-B', 1);
    }

    private function pesanan(StatusPesanan $status, string $kode, float $kg): Pesanan
    {
        $p = Pesanan::create([
            'kode' => $kode, 'user_id' => User::where('email', 'pembeli@jala.test')->value('id'), 'status' => $status, 'kurir' => 'penjual',
            'kirim_mulai' => now(), 'kirim_selesai' => now()->addHours(2), 'subtotal' => 56000 * $kg, 'total' => 56000 * $kg, 'total_acuan' => 62000 * $kg,
            'dibayar_pada' => now()->subHour(), 'selesai_pada' => $status === StatusPesanan::Selesai ? now() : null,
        ]);
        $p->item()->create(['produk_id' => $this->rawit->id, 'penjual_id' => $this->rawit->penjual_id, 'nama' => 'Cabai Rawit', 'satuan' => 'kg', 'jumlah' => $kg, 'harga' => 56000, 'harga_acuan' => 62000, 'subtotal' => 56000 * $kg]);

        return $p;
    }

    private function sebagai(string $siapa): void
    {
        $this->actingAs(User::where('email', "{$siapa}@jala.test")->firstOrFail(), 'sanctum');
    }

    public function test_statistik_penjual_hanya_menghitung_yang_selesai(): void
    {
        $this->actingAs($this->rawit->penjual->user, 'sanctum');

        $this->getJson('/api/penjual/statistik')->assertOk()
            ->assertJsonPath('bulan', now()->translatedFormat('F'))
            ->assertJsonPath('total', 112000)
            ->assertJsonPath('lalu', 0)
            ->assertJsonPath('kg', 2)
            ->assertJsonPath('pesanan', 1)
            ->assertJsonPath('di_bawah_acuan', 9.7)
            ->assertJsonPath('ramai', null)
            ->assertJsonPath('harian.6.nilai', 112000);
        $this->sebagai('pembeli');
        $this->getJson('/api/penjual/statistik')->assertForbidden();
    }

    public function test_transaksi_dan_laporan_admin(): void
    {
        $this->sebagai('admin');

        $this->getJson('/api/admin/transaksi')->assertOk()
            ->assertJsonPath('ditahan', 56000)
            ->assertJsonPath('menunggu', 1)
            ->assertJsonPath('cair_minggu', 112000)
            ->assertJsonCount(2, 'terbaru');
        $this->getJson('/api/admin/laporan')->assertOk()
            ->assertJsonPath('total', 112000)
            ->assertJsonPath('dihemat', 12000)
            ->assertJsonCount(5, 'bulanan')
            ->assertJsonPath('sengketa', 0);
    }

    public function test_admin_memperbarui_harga_acuan(): void
    {
        $this->sebagai('admin');
        $this->getJson('/api/admin/harga')->assertOk()->assertJsonCount(0, 'data'); // Baris contoh tidak tampil.

        Http::fake(['*' => Http::response([
            'request_data' => [['nasional' => 'Kepulauan Riau', 'today' => '28 Desember 2026']],
            'data' => [['name' => 'Ikan Kembung', 'today' => 38833]],
        ])]);
        $this->postJson('/api/admin/harga/perbarui')->assertOk()->assertJsonPath('data.0.harga', 38833)->assertJsonPath('data.0.wilayah', 'Kepulauan Riau');

        $this->sebagai('pembeli');
        $this->postJson('/api/admin/harga/perbarui')->assertForbidden();
    }

    public function test_panel_mati_memberi_pesan_yang_tampil_di_aplikasi(): void
    {
        $this->sebagai('admin');
        Http::fake(['*' => Http::response('rusak', 500)]);

        $this->postJson('/api/admin/harga/perbarui')->assertStatus(424)->assertJsonPath('message', 'Panel Harga tidak bisa dihubungi. Harga lama tetap dipakai.');
    }
}

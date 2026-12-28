<?php

namespace Tests\Feature;

use App\Models\HargaAcuan;
use App\Models\Pemberitahuan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class RiwayatHargaTest extends TestCase
{
    use RefreshDatabase;

    private User $pembeli;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
        $this->pembeli = User::where('email', 'pembeli@jala.test')->firstOrFail();
        $this->actingAs($this->pembeli, 'sanctum');
    }

    public function test_riwayat_hanya_dari_harga_asli(): void
    {
        // Hanya ada baris contoh, jadi belum ada riwayat.
        $this->getJson('/api/harga/riwayat')->assertOk()->assertJsonPath('pilihan', [])->assertJsonPath('acuan', null);

        Http::fake(['*' => Http::response([
            'request_data' => [['nasional' => 'Kepulauan Riau', 'today' => today()->format('j').' Desember 2026', 'yesterday' => '27 Desember 2026']],
            'data' => [['name' => 'Cabai Rawit Merah', 'today' => 88000, 'yesterday' => 86000]],
        ])]);
        $this->travelTo('2026-12-28 09:00');
        $this->artisan('jala:ambil-harga-acuan')->assertSuccessful();

        $this->getJson('/api/harga/riwayat')
            ->assertJsonPath('komoditas', 'Cabai Rawit')
            ->assertJsonPath('acuan', 88000)
            ->assertJsonCount(2, 'riwayat')
            ->assertJsonPath('riwayat.0.harga', 86000)
            ->assertJsonPath('harga', 56000);
    }

    public function test_pengingat_mengabari_sekali_saat_turun_lima_persen(): void
    {
        HargaAcuan::updateOrCreate(['komoditas' => 'Cabai Rawit', 'tanggal' => today()], ['satuan' => 'kg', 'harga' => 88000, 'sumber' => 'asli', 'is_contoh' => false]);
        $this->postJson('/api/harga/pengingat', ['komoditas' => 'Cabai Rawit', 'nyala' => true])->assertOk();
        $rawit = Produk::where('nama', 'Cabai Rawit')->firstOrFail();

        $rawit->update(['harga' => 54000]); // Turun 3,6%, belum dikabari.
        $this->artisan('jala:kabari-harga')->assertSuccessful();
        $this->assertSame(0, Pemberitahuan::count());

        $rawit->update(['harga' => 50000]);
        $this->artisan('jala:kabari-harga')->assertSuccessful();
        $this->artisan('jala:kabari-harga')->assertSuccessful();
        $this->assertSame('Cabai Rawit turun 11%', Pemberitahuan::sole()->judul);

        $this->postJson('/api/harga/pengingat', ['komoditas' => 'Cabai Rawit', 'nyala' => false])->assertOk();
        $this->getJson('/api/harga/riwayat?komoditas=Cabai%20Rawit')->assertJsonPath('diingatkan', false);
    }

    public function test_sumber_menyebut_semua_wilayah_yang_dipakai_grafik(): void
    {
        $this->travelTo('2026-12-28 09:00');
        foreach ([1 => 'Kepulauan Riau', 0 => 'rata-rata nasional'] as $lalu => $wilayah) {
            HargaAcuan::updateOrCreate(
                ['komoditas' => 'Cabai Rawit', 'tanggal' => today()->subDays($lalu)],
                ['satuan' => 'kg', 'harga' => 88000, 'sumber' => "Panel Harga, {$wilayah}", 'is_contoh' => false],
            );
        }

        $this->getJson('/api/harga/riwayat?komoditas=Cabai%20Rawit')->assertJsonPath('sumber', 'Panel Harga, Kepulauan Riau dan rata-rata nasional');
    }
}

<?php

namespace Tests\Feature;

use App\Models\HargaAcuan;
use App\Models\Produk;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class HargaAcuanTest extends TestCase
{
    use RefreshDatabase;

    /** Bentuk jawaban Panel Harga, hanya bagian yang dibaca. */
    private function panel(string $wilayah, array $harga): array
    {
        return [
            'status' => 'success',
            'request_data' => [['nasional' => $wilayah, 'today' => '28 Desember 2026']],
            'data' => collect($harga)->map(fn ($nilai, $nama) => ['name' => $nama, 'today' => $nilai])->values()->all(),
        ];
    }

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-12-28 09:00');
    }

    public function test_harga_daerah_didahulukan_dan_kosong_diganti_nasional(): void
    {
        Http::fake(fn ($r) => Http::response(str_contains($r->url(), 'province_id=10')
            ? $this->panel('Kepulauan Riau', ['Ikan Kembung' => 38833, 'Cabai Merah Besar' => 0, 'Cabai Rawit Merah' => 88095])
            : $this->panel('Nasional', ['Ikan Kembung' => 47397, 'Cabai Merah Besar' => 74631, 'Cabai Rawit Merah' => 94652])));

        $this->artisan('jala:ambil-harga-acuan')->assertSuccessful();

        $this->assertDatabaseHas('harga_acuan', ['komoditas' => 'Ikan Kembung', 'harga' => 38833, 'sumber' => 'Panel Harga Badan Pangan Nasional, Kepulauan Riau', 'is_contoh' => false]);
        $this->assertDatabaseHas('harga_acuan', ['komoditas' => 'Cabai Merah Besar', 'harga' => 74631, 'sumber' => 'Panel Harga Badan Pangan Nasional, rata-rata nasional']);
        $this->assertDatabaseHas('harga_acuan', ['komoditas' => 'Cabai Rawit', 'harga' => 88095]);
        $this->assertDatabaseCount('harga_acuan', 3);
    }

    public function test_harga_asli_menggantikan_contoh_di_produk(): void
    {
        $this->seed();
        Http::fake(['*' => Http::response($this->panel('Kepulauan Riau', ['Ikan Kembung' => 38833]))]);

        $this->artisan('jala:ambil-harga-acuan')->assertSuccessful();

        $this->assertSame(38833, Produk::where('nama', 'Ikan Kembung')->firstOrFail()->hargaAcuan());
    }

    public function test_harga_asli_kemarin_tetap_menang_atas_contoh_hari_ini(): void
    {
        $this->seed();
        HargaAcuan::create(['komoditas' => 'Ikan Kembung', 'satuan' => 'kg', 'harga' => 39000, 'sumber' => 'asli', 'tanggal' => today()->subDay()]);

        $this->assertSame(39000, Produk::where('nama', 'Ikan Kembung')->firstOrFail()->hargaAcuan());
    }

    public function test_panel_tidak_terjangkau_membiarkan_harga_lama(): void
    {
        HargaAcuan::create(['komoditas' => 'Ikan Kembung', 'satuan' => 'kg', 'harga' => 40000, 'sumber' => 'lama', 'tanggal' => today()->subDay()]);
        Http::fake(['*' => Http::response('rusak', 500)]);

        $this->artisan('jala:ambil-harga-acuan')->assertFailed();

        $this->assertSame([40000], HargaAcuan::pluck('harga')->all());
    }
}

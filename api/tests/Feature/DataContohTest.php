<?php

namespace Tests\Feature;

use App\Models\HargaAcuan;
use App\Models\Produk;
use App\Support\DataContoh;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class DataContohTest extends TestCase
{
    use RefreshDatabase;

    public function test_seeder_aman_dijalankan_dua_kali(): void
    {
        $this->seed();
        $hitung = fn () => array_map(fn ($t) => DB::table($t)->count(), ['users', 'penjual', 'produk', 'harga_acuan', 'penawaran', 'kasus', 'alamat']);
        $awal = $hitung();
        $this->seed();

        $this->assertSame([10, 5, 10, 11, 6, 3, 2], $awal);
        $this->assertSame($awal, $hitung());
    }

    public function test_tanggal_relatif_dan_kakap_layak_sampai_jumat_di_hari_apa_pun(): void
    {
        $kakap = DataContoh::PRODUK[6];
        $this->assertSame('Kakap Merah', $kakap['nama']);

        for ($i = 0; $i < 7; $i++) {
            $sekarang = CarbonImmutable::parse('2027-01-04 09:00')->addDays($i);
            $jumat = $sekarang->startOfDay()->next(CarbonImmutable::FRIDAY);

            foreach (DataContoh::PRODUK as $p) {
                $t = DataContoh::tanggal($p, $sekarang);
                $this->assertTrue($t['panen_pada']->lte($sekarang), $p['nama']);
                $this->assertTrue($t['layak_sampai']->gte($sekarang->startOfDay()), $p['nama']);
            }
            $this->assertTrue(DataContoh::tanggal($kakap, $sekarang)['layak_sampai']->gte($jumat), $sekarang->format('l'));
        }
    }

    public function test_harga_integer_dan_acuan_mengikuti_satuan_jual(): void
    {
        $this->seed();

        // Cabai Merah sengaja kemahalan, untuk kasus harga admin.
        foreach (Produk::where('nama', '!=', 'Cabai Merah')->get() as $produk) {
            $this->assertIsInt($produk->harga);
            $this->assertIsInt($produk->hargaAcuan());
            $this->assertLessThan($produk->hargaAcuan(), $produk->harga);
        }
        $this->assertSame(72500, Produk::where('satuan', 'sak')->sole()->hargaAcuan());
        $this->assertSame(39000, Produk::where('satuan', 'paket')->sole()->hargaAcuan());
    }

    public function test_penyegaran_hanya_menyentuh_produk_contoh(): void
    {
        $this->seed();
        $contoh = Produk::where('nama', 'Kakap Merah')->orderBy('id')->firstOrFail();
        $milikPengguna = Produk::where('nama', 'Ikan Tongkol')->sole();
        $milikPengguna->update(['is_contoh' => false, 'stok' => 1]);
        $contoh->update(['stok' => 0]);

        $this->travel(3)->days();
        $this->assertSame(0, Produk::tersedia()->where('nama', 'Ikan Kembung')->count());
        $this->artisan('jala:segarkan-contoh')->assertSuccessful();

        $this->assertSame(12.0, $contoh->fresh()->stok);
        $this->assertSame(1.0, $milikPengguna->fresh()->stok);
        $this->assertSame(1, Produk::tersedia()->where('nama', 'Ikan Kembung')->count());
        // Penyegaran tidak lagi mengarang harga acuan harian.
        $this->assertSame(11, HargaAcuan::count());
    }
}

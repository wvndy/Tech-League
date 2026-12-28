<?php

namespace Tests\Feature;

use App\Enums\StatusPesanan;
use App\Models\Alamat;
use App\Models\HargaAcuan;
use App\Models\KeranjangItem;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\Ulasan;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class BelanjaTest extends TestCase
{
    use RefreshDatabase;

    private User $pembeli;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
        // Pesanan contoh untuk admin tidak dihitung di sini.
        Pesanan::query()->delete();
        $this->pembeli = User::where('email', 'pembeli@jala.test')->firstOrFail();
        $this->actingAs($this->pembeli, 'sanctum');
    }

    private function produk(string $nama): Produk
    {
        return Produk::where('nama', $nama)->orderBy('id')->firstOrFail();
    }

    public function test_hanya_pembeli_yang_bisa_belanja(): void
    {
        $this->app['auth']->forgetGuards();
        $this->getJson('/api/produk')->assertUnauthorized();
        foreach (['petani', 'admin'] as $peran) {
            $this->actingAs(User::where('email', "{$peran}@jala.test")->firstOrFail(), 'sanctum');
            $this->getJson('/api/produk')->assertForbidden();
            $this->getJson('/api/keranjang')->assertForbidden();
        }
    }

    public function test_katalog_urut_paling_hemat_dan_membawa_acuan(): void
    {
        $data = $this->getJson('/api/produk')->assertOk()->assertJsonCount(10, 'data')->json('data');

        $rasio = array_map(fn ($p) => $p['harga'] / $p['acuan']['harga'], $data);
        $urut = $rasio;
        sort($urut);
        $this->assertSame($urut, $rasio);

        $beras = collect($data)->firstWhere('nama', 'Beras Premium 5 kg');
        $this->assertSame(72500, $beras['acuan']['harga']);
        $this->assertTrue($beras['acuan']['is_contoh']);
        $this->assertStringContainsString('Data contoh', $beras['acuan']['sumber']);
        $this->assertStringStartsWith('http', $beras['foto']);
        $this->assertFileExists(public_path(parse_url($beras['foto'], PHP_URL_PATH)));
    }

    public function test_acuan_yang_dipakai_adalah_yang_terbaru(): void
    {
        HargaAcuan::create(['komoditas' => 'Cabai Rawit', 'satuan' => 'kg', 'harga' => 1, 'sumber' => 'lama', 'is_contoh' => true, 'tanggal' => today()->subDay()]);

        $this->getJson('/api/produk/'.$this->produk('Cabai Rawit')->id)->assertJsonPath('data.acuan.harga', 62000);
    }

    public function test_cari_saring_dan_urut(): void
    {
        $nama = fn (string $q) => array_column($this->getJson("/api/produk?{$q}")->assertOk()->json('data'), 'nama');

        $this->assertCount(2, $nama('cari=kakap'));
        $this->assertCount(3, $nama('cari=bahar'));
        $this->assertSame([], $nama('cari=%25'));
        $this->assertCount(4, $nama('kategori=ikan'));
        // Rating dan terlaris hanya dari ulasan dan pesanan sungguhan, bukan angka contoh.
        $this->assertSame([], $nama('rating_min=4.8'));
        $kembung = $this->produk('Ikan Kembung');
        $pesanan = Pesanan::create(['kode' => 'JLA-UJI', 'user_id' => User::where('email', 'pembeli@jala.test')->value('id'), 'status' => StatusPesanan::Selesai, 'subtotal' => 114000, 'total' => 114000, 'total_acuan' => 126000]);
        $item = $pesanan->item()->create(['produk_id' => $kembung->id, 'penjual_id' => $kembung->penjual_id, 'nama' => $kembung->nama, 'satuan' => 'kg', 'jumlah' => 3, 'harga' => 38000, 'harga_acuan' => 42000, 'subtotal' => 114000]);
        Ulasan::create(['user_id' => $pesanan->user_id, 'pesanan_item_id' => $item->id, 'produk_id' => $kembung->id, 'bintang' => 5]);
        $this->assertSame(['Ikan Kembung'], $nama('rating_min=4.8'));
        $this->assertSame('Telur Ayam Negeri', $nama('urut=murah')[0]);
        $this->assertSame('Ikan Kembung', $nama('urut=laris')[0]);
        $this->getJson('/api/produk?urut=acak')->assertUnprocessable();
    }

    public function test_katalog_tidak_menjalankan_query_per_produk(): void
    {
        DB::enableQueryLog();
        $this->getJson('/api/produk')->assertOk();
        // Termasuk satu query gabungan untuk ulasan semua produk.
        $this->assertLessThanOrEqual(5, count(DB::getQueryLog()));
    }

    public function test_produk_habis_atau_lewat_masa_layak_tidak_tampil(): void
    {
        $this->produk('Cabai Rawit')->update(['stok' => 0]);
        $this->produk('Ikan Tongkol')->update(['layak_sampai' => today()->subDay()]);
        $this->produk('Paket Sayur Dapur')->update(['aktif' => false]);

        $this->getJson('/api/produk')->assertJsonCount(7, 'data');
        $this->getJson('/api/produk/'.$this->produk('Cabai Rawit')->id)->assertOk()->assertJsonPath('data.tersedia', false);
    }

    public function test_profil_penjual_hanya_berisi_produknya_tanpa_kontak(): void
    {
        $produk = $this->produk('Ikan Kembung');
        $jawab = $this->getJson("/api/penjual/{$produk->penjual_id}")->assertOk()->assertJsonPath('penjual.nama', 'H. Bahar')->assertJsonCount(3, 'produk');
        $this->assertStringNotContainsString('0812', $jawab->content());
        $this->assertStringNotContainsString('@jala.test', $jawab->content());
    }

    public function test_keranjang_menghitung_total_di_server(): void
    {
        $kembung = $this->produk('Ikan Kembung');
        $beras = $this->produk('Beras Premium 5 kg');

        // Harga dari HP diabaikan. Permintaan yang terulang tidak menggandakan.
        $this->putJson("/api/keranjang/{$kembung->id}", ['jumlah' => 2, 'harga' => 1])->assertOk();
        $this->putJson("/api/keranjang/{$kembung->id}", ['jumlah' => 2])->assertOk();
        $this->putJson("/api/keranjang/{$beras->id}", ['jumlah' => 1])->assertOk()
            ->assertJsonCount(2, 'item')
            ->assertJsonPath('subtotal', 2 * 38000 + 68000)
            ->assertJsonPath('hemat', 2 * 4000 + 4500);

        $this->putJson("/api/keranjang/{$kembung->id}", ['jumlah' => 0])->assertOk()->assertJsonCount(1, 'item');
        $this->assertSame(0, Pesanan::count());
    }

    public function test_keranjang_menolak_melebihi_stok(): void
    {
        $kakap = $this->produk('Kakap Merah');
        $this->putJson("/api/keranjang/{$kakap->id}", ['jumlah' => 13])->assertUnprocessable()->assertJsonPath('errors.jumlah.0', 'Stok tinggal 12 kg.');
        $this->putJson("/api/keranjang/{$kakap->id}", ['jumlah' => -1])->assertUnprocessable();
        $this->assertSame(0, KeranjangItem::count());
    }

    public function test_barang_yang_stoknya_turun_ditandai_dan_tidak_dijumlahkan(): void
    {
        $kakap = $this->produk('Kakap Merah');
        $this->putJson("/api/keranjang/{$kakap->id}", ['jumlah' => 10])->assertOk();
        $kakap->update(['stok' => 4]);

        $this->getJson('/api/keranjang')->assertJsonPath('item.0.masalah', 'Stok tinggal 4 kg.')->assertJsonPath('subtotal', 0);
    }

    public function test_keranjang_pengguna_lain_terpisah(): void
    {
        $this->putJson('/api/keranjang/'.$this->produk('Ikan Kembung')->id, ['jumlah' => 2])->assertOk();
        $this->actingAs(User::where('email', 'sari@jala.test')->firstOrFail(), 'sanctum');
        $this->getJson('/api/keranjang')->assertOk()->assertJsonCount(0, 'item');
    }

    public function test_alamat_tambah_dan_jadikan_utama(): void
    {
        $this->getJson('/api/alamat')->assertOk()->assertJsonCount(2, 'alamat');
        $this->postJson('/api/alamat', ['nama' => 'X', 'alamat' => 'pendek'])->assertJsonValidationErrors(['nama', 'alamat']);

        $baru = $this->postJson('/api/alamat', ['nama' => 'Cabang', 'alamat' => 'Jl. Contoh nomor 1, Batam', 'utama' => true])->assertCreated()->json('alamat.2');
        $this->assertFalse($baru['utama']);

        $this->postJson("/api/alamat/{$baru['id']}/utama")->assertOk();
        $this->assertSame(['Cabang'], $this->pembeli->alamat()->where('utama', true)->pluck('nama')->all());
    }

    public function test_alamat_orang_lain_tidak_bisa_diubah(): void
    {
        $sari = User::where('email', 'sari@jala.test')->firstOrFail();
        $milikSari = Alamat::create(['user_id' => $sari->id, 'nama' => 'Warung', 'alamat' => 'Alamat warung Bu Sari']);

        $this->postJson("/api/alamat/{$milikSari->id}/utama")->assertForbidden();
        $this->assertSame(1, $this->pembeli->alamat()->where('utama', true)->count());
    }
}

<?php

namespace Tests\Feature;

use App\Enums\StatusPesanan;
use App\Models\AuditLog;
use App\Models\KeranjangItem;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class PesananTest extends TestCase
{
    use RefreshDatabase;

    private User $pembeli;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
        // Pesanan contoh untuk admin tidak dihitung di sini.
        Pesanan::query()->delete();
        Storage::fake('local');
        $this->pembeli = User::where('email', 'pembeli@jala.test')->firstOrFail();
        $this->actingAs($this->pembeli, 'sanctum');
    }

    // ----- alat bantu -----

    private function produk(string $nama): Produk
    {
        return Produk::where('nama', $nama)->orderBy('id')->firstOrFail();
    }

    private function isi(string $nama, float $jumlah): Produk
    {
        $produk = $this->produk($nama);
        KeranjangItem::updateOrCreate(['user_id' => $this->pembeli->id, 'produk_id' => $produk->id], ['jumlah' => $jumlah]);

        return $produk;
    }

    private function pesan(array $ubah = []): TestResponse
    {
        $c = $this->getJson('/api/checkout')->assertOk()->json();

        return $this->postJson('/api/pesanan', [...collect($c)->only(['tanggal', 'slot', 'kurir', 'total'])->all(), ...$ubah]);
    }

    private function pesananBaru(): Pesanan
    {
        $this->isi('Telur Ayam Negeri', 5);

        return Pesanan::findOrFail($this->pesan()->assertCreated()->json('data.id'));
    }

    private function bayar(Pesanan $p, string $metode = 'dana'): TestResponse
    {
        return $this->postJson("/api/pesanan/{$p->id}/bayar", ['metode' => $metode, 'total' => $p->total]);
    }

    private function terima(Pesanan $p, array $ubah = []): TestResponse
    {
        return $this->post("/api/pesanan/{$p->id}/terima", [
            'foto' => UploadedFile::fake()->image('barang.jpg', 600, 400), 'dingin' => '1', 'berat' => '1', ...$ubah,
        ], ['Accept' => 'application/json']);
    }

    // ----- checkout -----

    public function test_checkout_menghitung_total_tanpa_menyimpan_apa_pun(): void
    {
        $telur = $this->isi('Telur Ayam Negeri', 5);

        $c = $this->getJson('/api/checkout')->assertOk()->json();
        $this->assertSame([137500, 8000, 2000, 147500, 'reguler'], [$c['subtotal'], $c['ongkir'], $c['biaya_layanan'], $c['total'], $c['kurir']]);
        $this->assertSame(today()->addDay()->toDateString(), $c['tanggal']);
        $this->assertSame($c['waktu'], $c['pilihan_waktu'][0]['label']);
        $this->assertSame(['dingin' => true, 'kargo' => false, 'reguler' => true], array_column($c['pilihan_kurir'], 'bisa', 'kode'));

        $this->getJson('/api/checkout?kurir=dingin')->assertOk()->assertJsonPath('total', 151500);
        $this->assertSame([0, $telur->stok], [Pesanan::count(), $telur->fresh()->stok]);
    }

    public function test_ikan_wajib_pendingin_dan_kargo_minimal_20_kg(): void
    {
        $this->isi('Ikan Kembung', 2);

        $this->getJson('/api/checkout')->assertOk()->assertJsonPath('kurir', 'dingin');
        $this->getJson('/api/checkout?kurir=reguler')->assertUnprocessable()->assertJsonPath('message', 'Ikan dan sayur wajib memakai pendingin.');
        $this->pesan(['kurir' => 'kargo'])->assertUnprocessable();
        $this->assertSame(0, Pesanan::count());
    }

    public function test_keranjang_kosong_dan_tanpa_alamat_ditolak(): void
    {
        $this->getJson('/api/checkout')->assertUnprocessable()->assertJsonPath('message', 'Keranjang masih kosong.');

        $this->isi('Telur Ayam Negeri', 5);
        $this->pembeli->alamat()->delete();
        $this->pesan()->assertUnprocessable()->assertJsonPath('message', 'Tambah alamat pengiriman dulu.');
        $this->assertSame(0, Pesanan::count());
    }

    public function test_pesanan_mengosongkan_keranjang_dan_memotong_stok_satu_kali(): void
    {
        $telur = $this->isi('Telur Ayam Negeri', 5);
        $isi = collect($this->getJson('/api/checkout')->json())->only(['tanggal', 'slot', 'kurir', 'total'])->all();

        $this->postJson('/api/pesanan', $isi)->assertCreated()->assertJsonPath('data.status', 'menunggu_pembayaran')->assertJsonCount(5, 'data.pilihan_bayar');
        // Ketukan kedua: keranjangnya sudah kosong.
        $this->postJson('/api/pesanan', $isi)->assertUnprocessable();

        $this->assertSame([1, 0, $telur->stok - 5], [Pesanan::count(), KeranjangItem::where('user_id', $this->pembeli->id)->count(), $telur->fresh()->stok]);
    }

    public function test_harga_yang_berubah_saat_checkout_ditolak(): void
    {
        $telur = $this->isi('Telur Ayam Negeri', 5);
        $isi = collect($this->getJson('/api/checkout')->json())->only(['tanggal', 'slot', 'kurir', 'total'])->all();
        $telur->update(['harga' => 30000]);

        $this->postJson('/api/pesanan', $isi)->assertConflict();
        $this->assertSame([0, 1], [Pesanan::count(), KeranjangItem::where('user_id', $this->pembeli->id)->count()]);
    }

    // ----- pembayaran -----

    public function test_bayar_berhasil_dan_ketukan_kedua_tidak_membayar_lagi(): void
    {
        $p = $this->pesananBaru();

        $this->bayar($p)->assertOk()->assertJsonPath('data.status', 'dibayar')->assertJsonPath('data.metode', 'DANA');
        $this->bayar($p, 'qris')->assertOk()->assertJsonPath('data.metode', 'DANA');
        $this->assertSame(1, AuditLog::where('aksi', 'pesanan.dibayar')->count());
    }

    public function test_ovo_total_salah_dan_metode_asing_tidak_membayar(): void
    {
        $p = $this->pesananBaru();

        $this->assertStringContainsString('OVO belum terhubung', $this->bayar($p, 'ovo')->assertUnprocessable()->json('message'));
        $this->bayar($p, 'tunai')->assertUnprocessable();
        $this->postJson("/api/pesanan/{$p->id}/bayar", ['metode' => 'dana', 'total' => 1])->assertConflict();
        $this->assertSame(StatusPesanan::MenungguPembayaran, $p->fresh()->status);
    }

    public function test_lewat_batas_bayar_tidak_bisa_dibayar_dan_stok_kembali(): void
    {
        $stok = $this->produk('Telur Ayam Negeri')->stok;
        $p = $this->pesananBaru();

        $this->travel(Pesanan::BATAS_BAYAR_MENIT + 1)->minutes();
        $this->bayar($p)->assertConflict();
        $this->artisan('jala:batalkan-pesanan')->assertSuccessful();
        $this->bayar($p)->assertConflict();

        $this->assertSame([StatusPesanan::Dibatalkan, $stok], [$p->fresh()->status, $this->produk('Telur Ayam Negeri')->stok]);
    }

    public function test_pesanan_yang_sudah_dibayar_tidak_ikut_dibatalkan(): void
    {
        $p = $this->pesananBaru();
        $this->bayar($p)->assertOk();

        $this->travel(2)->hours();
        $this->artisan('jala:batalkan-pesanan')->assertSuccessful();
        $this->assertSame(StatusPesanan::Dibayar, $p->fresh()->status);
    }

    // ----- pengiriman dan penerimaan -----

    public function test_kurir_simulasi_maju_satu_tahap_per_ketukan(): void
    {
        $p = $this->pesananBaru();
        $maju = fn (string $dari) => $this->postJson("/api/pesanan/{$p->id}/simulasi-kurir", ['dari' => $dari]);

        $maju('menunggu_pembayaran')->assertConflict();
        $this->bayar($p)->assertOk();
        $maju('dibayar')->assertOk()->assertJsonPath('data.status', 'diproses')->assertJsonPath('data.pengiriman.0.resi', null);
        $maju('dibayar')->assertOk()->assertJsonPath('data.status', 'diproses');
        $this->assertStringStartsWith('SIM-', $maju('diproses')->assertOk()->assertJsonPath('data.status', 'dikirim')->json('data.pengiriman.0.resi'));
        $maju('dikirim')->assertOk()->assertJsonPath('data.status', 'tiba');
        $maju('tiba')->assertConflict();
    }

    public function test_barang_diterima_harus_sudah_tiba_berfoto_dan_sesuai(): void
    {
        $p = $this->pesananBaru();
        $this->bayar($p)->assertOk();
        $this->terima($p)->assertConflict();

        $p->update(['status' => StatusPesanan::Tiba]);
        $this->terima($p, ['foto' => null])->assertUnprocessable();
        $this->terima($p, ['foto' => UploadedFile::fake()->create('jahat.php', 1, 'text/x-php')])->assertUnprocessable();
        $this->terima($p, ['berat' => '0'])->assertUnprocessable();
        $this->assertSame([StatusPesanan::Tiba, []], [$p->fresh()->status, Storage::disk('local')->allFiles()]);

        $this->terima($p)->assertOk()->assertJsonPath('data.status', 'selesai');
        $this->terima($p)->assertOk();
        $this->assertSame([$p->fresh()->foto_terima], Storage::disk('local')->allFiles());
        $this->assertSame(1, AuditLog::where('aksi', 'pesanan.selesai')->count());
    }

    // ----- riwayat dan akses -----

    public function test_riwayat_dipisah_menurut_status_dan_bisa_dibeli_lagi(): void
    {
        $jalan = $this->pesananBaru();
        $selesai = $this->pesananBaru();
        $selesai->update(['status' => StatusPesanan::Selesai]);

        $id = fn (string $q) => $this->getJson("/api/pesanan{$q}")->assertOk()->json('data.*.id');
        $this->assertSame([$selesai->id, $jalan->id], $id(''));
        $this->assertSame([$jalan->id], $id('?status=berjalan'));
        $this->assertSame([$selesai->id], $id('?status=selesai'));

        $this->produk('Telur Ayam Negeri')->update(['stok' => 3]);
        $this->postJson("/api/pesanan/{$selesai->id}/beli-lagi")->assertOk()->assertJson(['masuk' => 1, 'semua' => 1]);
        $this->assertSame(3.0, KeranjangItem::where('user_id', $this->pembeli->id)->sole()->jumlah);
        $this->produk('Telur Ayam Negeri')->update(['stok' => 0]);
        $this->postJson("/api/pesanan/{$selesai->id}/beli-lagi")->assertConflict();
    }

    public function test_pengguna_lain_tidak_bisa_menyentuh_pesanan(): void
    {
        $p = $this->pesananBaru();
        $this->bayar($p)->assertOk();
        $p->update(['status' => StatusPesanan::Tiba]);

        $this->actingAs(User::factory()->create(['peran' => 'pembeli']), 'sanctum');
        $this->getJson("/api/pesanan/{$p->id}")->assertForbidden();
        $this->bayar($p)->assertForbidden();
        $this->postJson("/api/pesanan/{$p->id}/simulasi-kurir", ['dari' => 'tiba'])->assertForbidden();
        $this->terima($p)->assertForbidden();
        $this->postJson("/api/pesanan/{$p->id}/beli-lagi")->assertForbidden();
        $this->assertSame([], $this->getJson('/api/pesanan')->assertOk()->json('data'));
        $this->assertSame(StatusPesanan::Tiba, $p->fresh()->status);
    }
}

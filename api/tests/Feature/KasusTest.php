<?php

namespace Tests\Feature;

use App\Models\AgentRun;
use App\Models\Approval;
use App\Models\AuditLog;
use App\Models\Kasus;
use App\Models\Pemberitahuan;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use App\Support\DataContoh;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/** Laporan pembeli, agen kasus, dan tindakan admin. Hanya jawaban Gemini yang ditiru. */
class KasusTest extends TestCase
{
    use RefreshDatabase;

    private const KELUHAN = 'Kakapnya sudah lembek dan berbau. Hubungi saya di 0812-3456-7890.';

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(today()->setTime(9, 0));
        $this->seed();
        config(['ai.providers.gemini.key' => 'kunci-uji', 'ai.model' => ['agen' => 'model-utama', 'gambar' => 'model-gambar', 'suara' => 'model-suara', 'cadangan' => 'model-cadangan']]);
        Http::preventStrayRequests();
        Storage::fake('local');
        $this->sebagai('admin');
    }

    // ----- alat bantu -----

    private function sebagai(string $siapa): User
    {
        $user = User::where('email', "{$siapa}@jala.test")->firstOrFail();
        $this->actingAs($user, 'sanctum');

        return $user;
    }

    private function panggil(array ...$tool): array
    {
        return ['id' => 'i', 'status' => 'requires_action', 'steps' => [
            ['type' => 'thought', 'signature' => 'ttd'],
            ...array_map(fn ($t) => ['type' => 'function_call', 'id' => uniqid('p'), 'name' => $t[0], 'arguments' => $t[1]], $tool),
        ]];
    }

    private function teks(string|array $isi): array
    {
        return ['id' => 'i', 'status' => 'completed', 'steps' => [['type' => 'model_output', 'content' => [['type' => 'text', 'text' => is_array($isi) ? json_encode($isi) : $isi]]]]];
    }

    private function gemini(array ...$jawaban): void
    {
        $urut = Http::sequence();
        foreach ($jawaban as $j) {
            $urut->push($j);
        }
        Http::fake(['*/interactions' => $urut]);
    }

    private function usul(string ...$kode): array
    {
        return $this->panggil(['usulkan_tindakan', [
            'ketidakpastian' => 'Penjual bisa saja salah ketik.',
            'tindakan' => array_map(fn ($k) => ['kode' => $k, 'alasan' => 'Sesuai bukti.'], $kode),
        ]]);
    }

    private function kasus(string $jenis): Kasus
    {
        return Kasus::where('jenis', $jenis)->firstOrFail();
    }

    /** Agen memeriksa kasus sampai usulannya jadi, lalu admin menindaklanjuti. */
    private function tindak(string $jenis, string ...$kode): Kasus
    {
        $kasus = $this->kasus($jenis);
        $this->gemini($this->panggil(['baca_kasus', []]), $this->usul(...$kode), $this->teks('Selesai.'));
        $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertCreated()->assertJsonPath('data.run.status', 'menunggu_persetujuan');
        $this->postJson("/api/admin/kasus/{$kasus->id}/arahan", ['arahan' => 'tindak'])->assertOk();

        return $kasus;
    }

    private function jalankan(array $pilih, array $konfirmasi = []): TestResponse
    {
        return $this->postJson('/api/admin/tindakan/jalankan', ['pilih' => $pilih, 'konfirmasi' => $konfirmasi]);
    }

    private function idTindakan(string $kode): string
    {
        return Approval::where('status', 'menunggu')->sole()->id.":{$kode}";
    }

    /** Pesanan milik pembeli demo yang barangnya baru tiba. */
    private function tiba(): Pesanan
    {
        $pesanan = Pesanan::where('kode', DataContoh::KODE_TERTAHAN)->sole();
        $pesanan->update(['user_id' => User::where('email', 'pembeli@jala.test')->sole()->id, 'status' => 'tiba']);
        $pesanan->pengiriman()->update(['status' => 'tiba', 'resi' => 'SIM-12345678', 'dikirim_pada' => now(), 'tiba_pada' => now()]);

        return $pesanan;
    }

    private function lapor(Pesanan $pesanan, array $lain = []): TestResponse
    {
        return $this->post("/api/pesanan/{$pesanan->id}/lapor", [
            'alasan' => 'Tidak segar', 'keterangan' => self::KELUHAN, 'foto' => UploadedFile::fake()->image('bukti.jpg', 640, 480), ...$lain,
        ], ['Accept' => 'application/json']);
    }

    // ----- deteksi -----

    public function test_pemeriksaan_menemukan_kasus_dari_isi_database(): void
    {
        $this->assertSame(
            ['harga' => 'Cabai Merah, Toko Segar Jaya', 'kedaluwarsa' => 'Koperasi Tani Makmur, sisa 46 paket', 'pengiriman' => DataContoh::KODE_TERTAHAN.', sudah 46 jam'],
            Kasus::orderBy('jenis')->pluck('ringkasan', 'jenis')->all(),
        );
        $this->artisan('jala:periksa-kasus');
        $this->assertSame(3, Kasus::count());

        $this->getJson('/api/admin/kasus')->assertOk()
            ->assertJsonCount(3, 'baru')
            ->assertJsonPath('baru.2.tingkat', 'sedang')
            ->assertJsonPath('pemeriksaan', ['produk' => 10, 'pesanan' => 1, 'jam' => '09.00'])
            ->assertJsonPath('platform', ['di_bawah_acuan' => 90, 'dana_ditahan' => 414000, 'bersengketa' => 0, 'penjual_aktif' => 5]);
    }

    public function test_kasus_ditutup_saat_sebabnya_hilang_dan_yang_dipantau_dibuka_lagi_besok(): void
    {
        $harga = $this->kasus('harga');
        $layak = $this->kasus('kedaluwarsa');
        $this->postJson("/api/admin/kasus/{$harga->id}/arahan", ['arahan' => 'pantau'])->assertOk()->assertJsonPath('data.arahan', 'Dipantau, dicek lagi besok');
        $layak->produk->update(['stok' => 0]);
        $this->artisan('jala:periksa-kasus');
        $this->assertSame(['diproses', 'selesai'], [$harga->fresh()->status->value, $layak->fresh()->status->value]);

        $this->travel(1)->days();
        $this->artisan('jala:periksa-kasus');
        $this->assertSame('baru', $harga->fresh()->status->value);
        $this->assertNull($harga->fresh()->arahan);
    }

    public function test_penyegaran_harian_mengembalikan_kasus_contoh(): void
    {
        $this->tindak('harga', 'nonaktifkan_produk');
        $id = $this->idTindakan('nonaktifkan_produk');
        $this->jalankan([$id], [$id])->assertOk();

        $this->travel(1)->days();
        $this->artisan('jala:segarkan-contoh');
        $this->artisan('jala:periksa-kasus');
        $this->assertTrue(Produk::where('nama', 'Cabai Merah')->sole()->aktif);
        $this->assertSame('baru', Kasus::where('jenis', 'harga')->sole()->status->value);
    }

    // ----- akses -----

    public function test_hanya_admin_yang_bisa_membuka_dan_memutuskan(): void
    {
        $id = $this->kasus('harga')->id;
        foreach (['pembeli', 'nelayan', 'koperasi'] as $peran) {
            $this->sebagai($peran);
            $this->getJson('/api/admin/kasus')->assertForbidden();
            $this->getJson("/api/admin/kasus/{$id}")->assertForbidden();
            $this->getJson('/api/admin/audit')->assertForbidden();
            $this->postJson("/api/admin/kasus/{$id}/periksa")->assertForbidden();
            $this->postJson("/api/admin/kasus/{$id}/arahan", ['arahan' => 'pantau'])->assertForbidden();
            $this->postJson("/api/admin/kasus/{$id}/putus", ['putusan' => 'refund', 'total' => 1, 'konfirmasi' => true])->assertForbidden();
            $this->jalankan(['x:y'])->assertForbidden();
        }
        $this->assertSame(0, AgentRun::count());
    }

    // ----- agen -----

    public function test_agen_memeriksa_harga_lalu_admin_menjalankan_tindakannya(): void
    {
        $kasus = $this->kasus('harga');
        $produk = $kasus->produk;
        $this->gemini(
            $this->panggil(['baca_kasus', []]),
            $this->panggil(['harga_acuan_bapanas', ['produk_id' => [$produk->id]]], ['riwayat_penjual', ['produk_id' => [$produk->id]]]),
            $this->usul('nonaktifkan_produk', 'minta_perbaikan_harga'),
            $this->teks('Usulan sudah dikirim.'),
        );
        $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertCreated()
            ->assertJsonCount(4, 'data.run.langkah')
            ->assertJsonPath('data.ketidakpastian', 'Penjual bisa saja salah ketik.')
            ->assertJsonPath('data.usulan.0.berisiko', true)
            ->assertJsonPath('data.usulan.1.berisiko', false)
            ->assertJsonPath('data.bisa_ditindak', true)
            ->assertJsonPath('data.produk.harga', 122000);

        // Usulan saja tidak mengubah apa pun, dan belum masuk daftar tindakan.
        $this->assertTrue($produk->fresh()->aktif);
        $this->getJson('/api/admin/tindakan')->assertJsonCount(0, 'data');

        $this->postJson("/api/admin/kasus/{$kasus->id}/arahan", ['arahan' => 'tindak'])->assertOk()->assertJsonPath('data.arahan', 'Menunggu persetujuan tindakan');
        $daftar = $this->getJson('/api/admin/tindakan')->assertJsonCount(1, 'data')->assertJsonCount(2, 'data.0.tindakan')->json('data.0.tindakan');
        [$risiko, $pesan] = array_column($daftar, 'id');

        $this->jalankan([$risiko, $pesan])->assertUnprocessable()->assertJsonPath('message', fn ($p) => str_contains($p, 'belum dikonfirmasi'));
        $this->assertTrue($produk->fresh()->aktif);
        $this->assertSame(0, Pemberitahuan::count());

        $this->jalankan([$risiko, $pesan], [$risiko])->assertOk()->assertJsonCount(0, 'data');
        $this->assertFalse($produk->fresh()->aktif);
        $this->assertSame(2, Pemberitahuan::where('user_id', $produk->penjual->user_id)->count());
        $this->assertSame('selesai', $kasus->fresh()->status->value);

        // Ketukan kedua tidak menjalankan lagi.
        $this->jalankan([$risiko, $pesan], [$risiko])->assertConflict();
        $this->assertSame(2, Pemberitahuan::count());
        $this->assertSame(1, AuditLog::where('aksi', 'kasus.nonaktifkan_produk')->count());
    }

    public function test_hanya_tindakan_yang_dicentang_dan_diusulkan_yang_jalan(): void
    {
        $this->tindak('harga', 'nonaktifkan_produk', 'minta_perbaikan_harga');
        $asing = $this->idTindakan('kembalikan_dana');
        $this->jalankan([$asing], [$asing])->assertUnprocessable();

        $this->jalankan([$this->idTindakan('minta_perbaikan_harga')])->assertOk();
        $this->assertTrue(Produk::where('nama', 'Cabai Merah')->sole()->aktif);
        $this->assertSame(1, Pemberitahuan::count());
    }

    public function test_pesanan_tertahan_dikembalikan_dengan_stoknya(): void
    {
        $pesanan = Pesanan::where('kode', DataContoh::KODE_TERTAHAN)->sole();
        $kakap = $pesanan->item->first()->produk;
        $this->tindak('pengiriman', 'kembalikan_dana');
        $id = $this->idTindakan('kembalikan_dana');
        $this->jalankan([$id])->assertUnprocessable();
        $this->jalankan([$id], [$id])->assertOk();

        $this->assertSame('dikembalikan', $pesanan->fresh()->status->value);
        $this->assertSame($kakap->stok + 5, $kakap->fresh()->stok);
        $this->actingAs($kakap->penjual->user, 'sanctum');
        $this->getJson('/api/penjual/beranda')->assertJsonCount(0, 'kirim')->assertJsonPath('uang', ['cair' => 0, 'ditahan' => 0])->assertJsonCount(1, 'pemberitahuan');
        $this->getJson('/api/penjual/pengiriman?status=perlu')->assertJsonCount(0, 'data');
        $this->postJson('/api/penjual/pengiriman/'.$pesanan->pengiriman->first()->id.'/kirim', ['resi' => 'JNE-12345678'])->assertConflict();
    }

    public function test_dana_tidak_dikembalikan_jika_penjual_keburu_mengirim(): void
    {
        $pesanan = Pesanan::where('kode', DataContoh::KODE_TERTAHAN)->sole();
        $this->tindak('pengiriman', 'kembalikan_dana');
        $id = $this->idTindakan('kembalikan_dana');
        $this->actingAs($pesanan->item->first()->produk->penjual->user, 'sanctum');
        $this->postJson('/api/penjual/pengiriman/'.$pesanan->pengiriman->first()->id.'/kirim', ['resi' => 'JNE-12345678'])->assertOk();

        $this->sebagai('admin');
        $this->jalankan([$id], [$id])->assertConflict();
        $this->assertSame('dikirim', $pesanan->fresh()->status->value);
        $this->artisan('jala:periksa-kasus');
        $this->assertSame(['selesai', 'ditolak'], [$this->kasus('pengiriman')->status->value, Approval::sole()->status->value]);
    }

    public function test_server_menolak_usulan_agen_yang_tidak_sah(): void
    {
        $kasus = $this->kasus('pengiriman');
        $this->gemini(
            $this->usul('ingatkan_kirim'),
            $this->panggil(['baca_kasus', []]),
            $this->usul('nonaktifkan_produk'),
            $this->usul('ingatkan_kirim', 'kembalikan_dana'),
            $this->teks('Saya tidak bisa.'),
        );
        $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertCreated()
            ->assertJsonPath('data.run.status', 'gagal')->assertJsonPath('data.bisa_ditindak', false);
        $this->assertSame(0, Approval::count());

        // Tanpa usulan tidak bisa ditindaklanjuti, tetapi masih bisa dipantau.
        $this->postJson("/api/admin/kasus/{$kasus->id}/arahan", ['arahan' => 'tindak'])->assertConflict();
        $this->postJson("/api/admin/kasus/{$kasus->id}/arahan", ['arahan' => 'pantau'])->assertOk();
        $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertConflict();
    }

    public function test_kunci_kosong_gagal_dan_agen_berjalan_tidak_digandakan(): void
    {
        $kasus = $this->kasus('harga');
        config(['ai.providers.gemini.key' => null]);
        $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertJsonPath('data.run.status', 'gagal');

        Queue::fake();
        $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertJsonPath('data.run.status', 'berjalan');
        $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertJsonPath('data.run.status', 'berjalan');
        $this->assertSame(2, AgentRun::count());
        $this->postJson("/api/admin/kasus/{$kasus->id}/arahan", ['arahan' => 'pantau'])->assertConflict();

        $this->travel(3)->minutes();
        $this->getJson("/api/admin/kasus/{$kasus->id}")->assertJsonPath('data.run.status', 'gagal');
    }

    // ----- sengketa -----

    public function test_laporan_menahan_dana_sampai_admin_memutuskan(): void
    {
        $pesanan = $this->tiba();
        $this->sebagai('pembeli');
        $this->lapor($pesanan, ['keterangan' => 'Busuk'])->assertUnprocessable()->assertJsonValidationErrors('keterangan');
        $this->lapor($pesanan, ['foto' => null])->assertUnprocessable()->assertJsonValidationErrors('foto');
        $this->lapor($pesanan, ['alasan' => 'Iseng'])->assertUnprocessable();
        $this->assertSame(0, Kasus::where('jenis', 'sengketa')->count());

        $this->lapor($pesanan)->assertOk()->assertJsonPath('data.dilaporkan', true)->assertJsonPath('data.status', 'tiba');
        $this->lapor($pesanan)->assertOk();
        $kasus = Kasus::where('jenis', 'sengketa')->sole();
        Storage::disk('local')->assertExists($kasus->foto);

        $this->post("/api/pesanan/{$pesanan->id}/terima", ['foto' => UploadedFile::fake()->image('a.jpg'), 'dingin' => '1', 'berat' => '1'], ['Accept' => 'application/json'])
            ->assertConflict();
        $this->assertSame('tiba', $pesanan->fresh()->status->value);
    }

    public function test_lapor_hanya_oleh_pemilik_dan_setelah_barang_tiba(): void
    {
        $pesanan = $this->tiba();
        $this->actingAs(User::where('name', 'Kantin Polibatam')->sole(), 'sanctum');
        $this->lapor($pesanan)->assertForbidden();

        $this->sebagai('pembeli');
        $pesanan->update(['status' => 'dikirim']);
        $this->lapor($pesanan)->assertConflict();
        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    public function test_agen_membaca_foto_bukti_tanpa_data_pribadi(): void
    {
        $pesanan = $this->tiba();
        $this->sebagai('pembeli');
        $this->lapor($pesanan);
        $this->sebagai('admin');
        $kasus = $this->kasus('sengketa');
        $this->gemini(
            $this->panggil(['baca_kasus', []]),
            $this->panggil(['cek_pengiriman', []], ['baca_foto_bukti', []]),
            $this->teks(['bahan_pangan' => true, 'terlihat' => 'Ikan dengan mata keruh.', 'jelas' => true]),
            $this->usul('kembalikan_dana'),
            $this->teks('Selesai.'),
        );
        $isi = $this->postJson("/api/admin/kasus/{$kasus->id}/periksa")->assertCreated()
            ->assertJsonPath('data.run.status', 'menunggu_persetujuan')
            ->assertJsonPath('data.run.langkah.2.ringkasan', 'Ikan dengan mata keruh.')
            ->assertJsonPath('data.dana', 414000)->json('data');

        $kirim = Http::recorded()->map(fn ($r) => $r[0]->body())->implode("\n");
        $this->assertStringContainsString('lembek', $kirim);
        foreach (['0812-3456-7890', 'Warung Apip', 'pembeli@jala.test', 'Botania'] as $rahasia) {
            $this->assertStringNotContainsString($rahasia, $kirim);
        }
        $this->assertTrue(Http::recorded()->contains(fn ($r) => $r[0] instanceof Request && $r[0]->data()['model'] === 'model-gambar'));

        // Foto hanya terbuka lewat alamat bertanda tangan.
        $this->get($isi['foto'])->assertOk()->assertHeader('content-type', 'image/jpeg');
        $this->getJson("/api/kasus/{$kasus->id}/foto")->assertForbidden();
    }

    #[DataProvider('putusan')]
    public function test_admin_memutuskan_sengketa(string $putusan, string $status, int $cair): void
    {
        $pesanan = $this->tiba();
        $kakap = $pesanan->item->first()->produk;
        $this->sebagai('pembeli');
        $this->lapor($pesanan);
        $this->sebagai('admin');
        $jalur = '/api/admin/kasus/'.$this->kasus('sengketa')->id.'/putus';

        $this->postJson($jalur, ['putusan' => $putusan, 'total' => 414000])->assertUnprocessable();
        $this->postJson($jalur, ['putusan' => $putusan, 'total' => 1, 'konfirmasi' => true])->assertConflict();
        $this->assertSame('tiba', $pesanan->fresh()->status->value);

        $this->postJson($jalur, ['putusan' => $putusan, 'total' => 414000, 'konfirmasi' => true])->assertOk()->assertJsonPath('data.terbuka', false);
        $this->postJson($jalur, ['putusan' => 'refund', 'total' => 414000, 'konfirmasi' => true])->assertConflict();
        $this->assertSame($status, $pesanan->fresh()->status->value);
        // Barangnya sudah di pembeli, jadi stok tidak bertambah.
        $this->assertSame($kakap->stok, $kakap->fresh()->stok);

        $this->actingAs($kakap->penjual->user, 'sanctum');
        $this->getJson('/api/penjual/beranda')->assertJsonPath('uang', ['cair' => $cair, 'ditahan' => 0]);
    }

    public static function putusan(): array
    {
        return ['dana kembali' => ['refund', 'dikembalikan', 0], 'dana diteruskan' => ['terus', 'selesai', 400000]];
    }

    // ----- audit -----

    public function test_audit_log_bisa_disaring_menurut_pelaku(): void
    {
        $this->tindak('harga', 'minta_perbaikan_harga');
        $pelaku = fn (string $s) => collect($this->getJson("/api/admin/audit?pelaku={$s}")->assertOk()->json('data'))->pluck('pelaku')->unique()->values()->all();

        $this->assertSame(['Agen'], $pelaku('agen'));
        $this->assertSame(['Admin'], $pelaku('admin'));
        $this->assertSame(['Sistem'], $pelaku('sistem'));
        $this->assertEqualsCanonicalizing(['Agen', 'Admin', 'Sistem'], $pelaku('semua'));
        $this->getJson('/api/admin/audit?pelaku=lain')->assertUnprocessable();
    }
}

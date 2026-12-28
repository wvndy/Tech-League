<?php

namespace Tests\Feature;

use App\Models\KeranjangItem;
use App\Models\Pemberitahuan;
use App\Models\Pengiriman;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** Kabar yang muncul dari kejadian nyata, hanya untuk pemiliknya. */
class PemberitahuanTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
        Pesanan::query()->delete();
    }

    private function sebagai(string $siapa): User
    {
        $user = User::where('email', "{$siapa}@jala.test")->firstOrFail();
        $this->actingAs($user, 'sanctum');

        return $user;
    }

    public function test_bayar_dan_antar_memberi_kabar_ke_pihak_yang_tepat(): void
    {
        $pembeli = $this->sebagai('pembeli');
        $rawit = Produk::where('nama', 'Cabai Rawit')->firstOrFail();
        KeranjangItem::create(['user_id' => $pembeli->id, 'produk_id' => $rawit->id, 'jumlah' => 2]);
        $c = $this->getJson('/api/checkout')->assertOk()->json();
        $id = $this->postJson('/api/pesanan', collect($c)->only(['tanggal', 'slot', 'total'])->all())->assertCreated()->json('data.id');
        $this->postJson("/api/pesanan/{$id}/bayar", ['metode' => 'dana', 'total' => $c['total']])->assertOk();

        // Pembeli tidak diberi kabar tentang ketukannya sendiri.
        $this->getJson('/api/pemberitahuan')->assertOk()->assertJsonPath('baru', 0);

        $penjual = $rawit->penjual->user;
        $this->actingAs($penjual, 'sanctum');
        $kiriman = Pengiriman::where('pesanan_id', $id)->firstOrFail();
        $this->getJson('/api/pemberitahuan')
            ->assertJsonPath('baru', 1)
            ->assertJsonPath('data.0.judul', 'Pesanan baru sudah dibayar')
            ->assertJsonPath('data.0.tujuan', "/toko/pengiriman/{$kiriman->id}");

        $this->postJson("/api/penjual/pengiriman/{$kiriman->id}/kirim")->assertOk();

        $this->sebagai('pembeli');
        $this->getJson('/api/pemberitahuan')
            ->assertJsonPath('baru', 1)
            ->assertJsonPath('data.0.judul', 'Pesananmu di jalan')
            ->assertJsonPath('data.0.tujuan', "/pesanan/{$id}");
    }

    public function test_hanya_milik_sendiri_yang_bisa_ditandai_dibaca(): void
    {
        $pembeli = $this->sebagai('pembeli');
        $petani = User::where('email', 'petani@jala.test')->firstOrFail();
        Pemberitahuan::untuk($petani->id, 'Untuk petani', 'Isi');
        Pemberitahuan::untuk($pembeli->id, 'Satu', 'Isi');
        Pemberitahuan::untuk($pembeli->id, 'Dua', 'Isi');

        $milikPetani = Pemberitahuan::where('user_id', $petani->id)->value('id');
        $this->postJson('/api/pemberitahuan/dibaca', ['id' => $milikPetani])->assertOk()->assertJsonPath('baru', 2);
        $this->assertNull(Pemberitahuan::find($milikPetani)->dibaca_pada);

        $satu = Pemberitahuan::where('judul', 'Satu')->value('id');
        $this->postJson('/api/pemberitahuan/dibaca', ['id' => $satu])->assertJsonPath('baru', 1)->assertJsonCount(2, 'data');
        $this->postJson('/api/pemberitahuan/dibaca')->assertJsonPath('baru', 0);
        $this->assertSame(1, Pemberitahuan::whereNull('dibaca_pada')->count());
    }

    public function test_tanpa_masuk_ditolak(): void
    {
        $this->getJson('/api/pemberitahuan')->assertUnauthorized();
    }
}

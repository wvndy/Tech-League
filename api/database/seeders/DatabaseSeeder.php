<?php

namespace Database\Seeders;

use App\Enums\Kurir;
use App\Enums\MetodeBayar;
use App\Enums\Peran;
use App\Enums\StatusPenawaran;
use App\Enums\StatusPengiriman;
use App\Models\HargaAcuan;
use App\Models\Penawaran;
use App\Models\Penjual;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use App\Support\DataContoh;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class DatabaseSeeder extends Seeder
{
    /** Aman dijalankan ulang: data yang sudah ada tidak digandakan. */
    public function run(): void
    {
        DB::transaction(function () {
            foreach (DataContoh::AKUN as $akun) {
                $this->buatAkun($akun, DataContoh::SANDI_DEMO, true);
            }
            foreach (DataContoh::FIGURAN as $akun) {
                $this->buatAkun($akun, Str::random(40), false);
            }

            foreach (DataContoh::PENJUAL as $nama => $data) {
                Penjual::firstOrCreate(
                    ['user_id' => User::where('name', $nama)->firstOrFail()->id],
                    ['nama' => $nama, 'is_contoh' => true, ...$data],
                );
            }

            foreach (DataContoh::PRODUK as $p) {
                Produk::firstOrCreate(
                    ['nama' => $p['nama'], 'penjual_id' => Penjual::where('nama', $p['penjual'])->firstOrFail()->id],
                    [
                        ...collect($p)->only(['komoditas', 'kategori', 'satuan', 'isi_kg', 'harga', 'stok', 'rating', 'jumlah_ulasan', 'jumlah_terjual', 'catatan']),
                        ...DataContoh::tanggal($p),
                        'foto' => "foto/{$p['foto']}.jpg",
                        'is_contoh' => true,
                    ],
                );
            }

            $pembeli = User::where('email', 'pembeli@jala.test')->firstOrFail();
            $pembeli->alamat()->firstOrCreate(['nama' => 'Warung Apip'], ['alamat' => 'Jl. Ahmad Yani, Batam Center, Batam 29432', 'patokan' => 'Dekat pasar pagi', 'utama' => true]);
            $pembeli->alamat()->firstOrCreate(['nama' => 'Rumah'], ['alamat' => 'Tiban Indah, Sekupang, Batam 29425']);

            foreach (DataContoh::PENAWARAN as [$produk, $penjual, $nama, $jumlah, $harga, $pesanan, $rating]) {
                Penawaran::firstOrCreate(
                    [
                        'produk_id' => Produk::where('nama', $produk)->whereRelation('penjual', 'nama', $penjual)->firstOrFail()->id,
                        'pembeli_id' => User::where('name', $nama)->firstOrFail()->id,
                        'is_contoh' => true,
                    ],
                    ['jumlah' => $jumlah, 'harga' => $harga, 'status' => StatusPenawaran::Menunggu, 'pembeli_jumlah_pesanan' => $pesanan, 'pembeli_rating' => $rating],
                );
            }

            $this->buatPesananTertahan();
        });

        // Acuan contoh hanya untuk pengembangan dan tes. Di server, jala:ambil-harga-acuan yang mengisinya.
        foreach (DataContoh::ACUAN as [$komoditas, $harga, $satuan]) {
            HargaAcuan::firstOrCreate(
                ['komoditas' => $komoditas, 'tanggal' => today()->startOfDay()],
                ['harga' => $harga, 'satuan' => $satuan, 'sumber' => 'Data contoh, bukan harga resmi Bapanas', 'is_contoh' => true],
            );
        }

        Artisan::call('jala:segarkan-contoh');
        Artisan::call('jala:periksa-kasus');
    }

    private function buatPesananTertahan(): void
    {
        $kakap = Produk::where('nama', 'Kakap Merah')->whereRelation('penjual', 'nama', 'Pak Samsul')->firstOrFail();
        $pesanan = Pesanan::firstOrCreate(['kode' => DataContoh::KODE_TERTAHAN], [
            ...DataContoh::tertahan(),
            'user_id' => User::where('name', 'Warung Bu Sari')->firstOrFail()->id,
            'alamat_kirim' => 'Pasar Botania, Batam Center, Batam 29433',
            'kurir' => Kurir::Penjual,
            'metode_bayar' => MetodeBayar::Dana,
            'subtotal' => 400000, 'ongkir' => 12000, 'biaya_layanan' => 2000, 'total' => 414000, 'total_acuan' => 425000,
        ]);
        if ($pesanan->wasRecentlyCreated) {
            $pesanan->item()->create(['produk_id' => $kakap->id, 'penjual_id' => $kakap->penjual_id, 'nama' => $kakap->nama, 'satuan' => 'kg', 'jumlah' => 5, 'harga' => 80000, 'harga_acuan' => 85000, 'subtotal' => 400000]);
            $pesanan->pengiriman()->create(['penjual_id' => $kakap->penjual_id, 'status' => StatusPengiriman::Menunggu]);
        }
    }

    private function buatAkun(array $akun, string $sandi, bool $demo): void
    {
        if (User::where('email', $akun['email'])->exists()) {
            return;
        }

        $user = new User(['name' => $akun['name'], 'email' => $akun['email'], 'no_hp' => $akun['no_hp'], 'password' => $sandi]);
        $user->peran = Peran::from($akun['peran']);
        $user->is_demo = $demo;
        $user->hp_terverifikasi_pada = now();
        $user->save();
    }
}

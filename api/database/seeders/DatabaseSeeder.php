<?php

namespace Database\Seeders;

use App\Enums\Peran;
use App\Enums\StatusKasus;
use App\Enums\StatusPenawaran;
use App\Models\Kasus;
use App\Models\Penawaran;
use App\Models\Penjual;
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

            foreach (DataContoh::KASUS as $kasus) {
                Kasus::firstOrCreate(['judul' => $kasus['judul'], 'is_contoh' => true], [...$kasus, 'status' => StatusKasus::Baru]);
            }
        });

        // Mengisi harga acuan hari ini.
        Artisan::call('jala:segarkan-contoh');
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

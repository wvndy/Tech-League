# JALA

Aplikasi Android untuk membeli bahan segar langsung dari petani, nelayan, dan koperasi di Batam. Agen AI membantu menyusun belanjaan, listing produk, jawaban tawaran, dan pemeriksaan kasus. Agen hanya mengusulkan: tidak ada yang dijalankan sebelum disetujui orang.

Dibuat untuk Tech League 2026 (Software Development).

**[Unduh APK](https://github.com/wvndy/Tech-League/releases/latest)**

## Coba di HP

1. Buka [halaman rilis](https://github.com/wvndy/Tech-League/releases/latest) dari HP Android dan unduh berkas `.apk`. Perlu Android 7.0 ke atas dengan prosesor 64-bit (arm64).
2. Buka berkasnya. Kalau HP meminta izin memasang dari sumber ini, izinkan untuk browser yang kamu pakai.
3. Buka JALA, lalu masuk dengan salah satu akun contoh di bawah. Aplikasinya langsung terhubung ke server JALA, jadi tidak perlu menjalankan apa pun di komputer.

### Akun contoh

| Peran | Email | Kata sandi |
|---|---|---|
| Pembeli | `pembeli@jala.test` | `contoh1234` |
| Petani | `petani@jala.test` | `contoh1234` |
| Nelayan | `nelayan@jala.test` | `contoh1234` |
| Koperasi | `koperasi@jala.test` | `contoh1234` |

Akun ini dipakai bersama dan isinya data contoh. Akun admin sengaja tidak dicantumkan.

## Contoh penggunaan

Belanja lewat agen, masuk sebagai pembeli:

1. Buka tab **AI** dan tulis: `20 kg kakap dan 10 kg cabai rawit untuk hari Jumat, bandingkan dengan harga acuan`.
2. Agen memanggil alat satu per satu dan langkahnya tampil di layar: mencari di katalog, memeriksa stok, memeriksa masa layak, lalu membandingkan harga.
3. Kalau stok satu penjual tidak cukup, agen bertanya dulu apakah boleh dari dua penjual.
4. Agen menyusun draf pesanan. Periksa penjual, harga, ongkir, dan totalnya, lalu tekan **Setujui draf**. Sebelum tombol itu ditekan, tidak ada pesanan yang dibuat.
5. Pilih cara bayar dan selesaikan pembayaran simulasinya, lalu lacak pesanannya.

Berjualan lewat agen, masuk sebagai petani:

1. Buka tab **AI**, ambil foto hasil panen, lalu ceritakan jumlah dan waktu panennya.
2. Kalau foto dan cerita tidak cocok, agen bertanya mana yang benar.
3. Periksa draf dan saran harganya, ubah kalau perlu, lalu tekan **Terbitkan**.

## Yang masih simulasi

- Pembayaran tidak memindahkan uang. Setelah draf disetujui, sistem membuat pesanan, menahan stok 30 menit, mencocokkan total, lalu mencatat dananya tertahan sampai pembeli menerima barang.
- Penjual, produk, dan transaksi bawaan seeder adalah data contoh yang fiktif.

## Fitur

### Pembeli

- Katalog, halaman penjual, keranjang, alamat, checkout, dan pembayaran
- Lacak pesanan, terima barang, lapor masalah dengan foto, ulasan, dan beli lagi
- Tawar harga dan chat dengan penjual
- Riwayat harga acuan dan pengingat saat harga turun
- JALA AI: tulis kebutuhanmu, agen menyusun draf pesanan

### Petani, nelayan, dan koperasi

- Pasang listing dari foto, suara, atau tulisan. Tanpa sinyal, draf disimpan dulu lalu dikirim lagi.
- Atur stok dan ongkir. Penjual mengantar pesanannya sendiri.
- Jawab tawaran sendiri atau minta usulan agen
- Statistik penjualan, notifikasi, dan chat

### Admin

- Masuk hanya lewat email dan tidak bisa mendaftar sendiri
- Kasus janggal: harga, kedaluwarsa, pengiriman, dan sengketa
- Moderasi laporan konten, transaksi, harga acuan, laporan bulanan (CSV), dan jejak audit

## Agen AI

| Agen | Dipakai | Yang dibaca | Yang diusulkan |
|---|---|---|---|
| Belanja | Pembeli | katalog, stok, masa layak, harga acuan, riwayat penjual | draf pesanan |
| Listing | Penjual | foto, rekaman suara, daftar komoditas | draf listing |
| Penawaran | Penjual | tawaran masuk, stok, masa layak, harga acuan | jawaban tiap tawaran |
| Kasus | Admin | data kasus, foto bukti, pengiriman, stok, harga acuan, riwayat penjual | tindakan |

Aplikasi membuat permintaan, pekerja antrean di server memanggil Gemini beserta alatnya, lalu hasilnya disimpan sebagai draf. Pengguna memeriksa draf itu, menyetujui atau menolaknya, dan baru server menjalankannya.

Pengamannya:

- Kunci Gemini hanya ada di server.
- Nomor HP dan email yang ikut terketik disamarkan sebelum dikirim ke Gemini.
- Tulisan pengguna, nama produk, dan isi foto diperlakukan sebagai data, bukan perintah.
- Batas bawaan per pengguna: 1 proses berjalan dan 20 per hari. Tiap proses paling banyak 8 panggilan model dan 60 detik. Angkanya diatur lewat `AI_MAKS_*`.
- Model bawaan `gemini-3.5-flash-lite`, dengan `gemini-3.1-flash-lite` sebagai cadangan.

## Harga acuan

Diambil dari Panel Harga Badan Pangan Nasional pukul 08.00 dan 14.00 WIB. Yang dipakai harga Provinsi Kepulauan Riau; kalau komoditasnya kosong, rata-rata nasional. Aplikasi menyebut wilayah angka yang tampil.

## Teknologi

- Aplikasi: Flutter, Riverpod, go_router, Dio, efek kaca dengan shader sendiri, huruf Inter. Versi: Flutter 3.50.1, Dart 3.14.0, Riverpod 3.5.0, go_router 18.2.1, Dio 5.11.1
- Server: Laravel 13, PHP 8.3+, MySQL, Sanctum, antrean database, `laravel/ai`. Versi: Laravel 13.49.0, `laravel/ai` 1.7.0, Sanctum 4.5.0, MySQL 8.0
- Produksi: FrankenPHP dan systemd

## Isi repo

```
app/    aplikasi Android (Flutter)
api/    REST API, agen AI, dan tugas terjadwal (Laravel)
docs/   rancangan UI
```

## Menjalankan di komputer

Perlu PHP 8.3+, Composer, MySQL 8, Flutter 3.50+, HP Android atau emulator, dan kunci API Gemini.

### 1. API

```bash
cd api
composer install
cp .env.example .env
php artisan key:generate
```

Buat database MySQL `jala`, isi `DB_*` dan `GEMINI_API_KEY` di `.env`, lalu:

```bash
php artisan migrate --seed
php artisan serve
```

Buka dua terminal lagi di folder `api`, masing-masing satu perintah:

```bash
php artisan queue:work --timeout=90
```

```bash
php artisan schedule:work
```

Tanpa `queue:work`, agen AI tidak pernah jalan.

Seeder mengisi harga acuan contoh. Untuk mengambil yang asli sekarang:

```bash
php artisan jala:ambil-harga-acuan
```

### 2. Aplikasi

```bash
cd app
flutter pub get
flutter run
```

Alamat bawaannya `http://10.0.2.2:8000/api`, untuk emulator. Untuk HP asli di WiFi yang sama, jalankan API dengan `php artisan serve --host=0.0.0.0`, lalu:

```bash
flutter run --dart-define=API_URL=http://IP-KOMPUTER:8000/api
```

APK rilis:

```bash
flutter build apk --release --target-platform android-arm64 --dart-define=API_URL=https://domain-servermu/api --android-skip-build-dependency-validation
```

Seeder membuat akun contoh yang sama seperti di atas. Kata sandinya ada di konstanta `SANDI_DEMO`, berkas `api/app/Support/DataContoh.php`. Ganti kalau servermu dibuka untuk umum.

Akun baru diverifikasi dengan kode OTP lewat email. Dengan `MAIL_MAILER=log` (bawaan), kodenya tertulis di `api/storage/logs/laravel.log`.

## Variabel lingkungan

Semua ada di `api/.env`, contohnya di `api/.env.example`. Yang perlu diperhatikan:

| Variabel | Isi |
|---|---|
| `APP_KEY` | Dibuat oleh `php artisan key:generate` |
| `APP_URL` | Alamat API di server |
| `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` | Koneksi MySQL |
| `GEMINI_API_KEY` | Kunci dari Google AI Studio. Hanya di server. |
| `AI_MODEL_AGEN`, `AI_MODEL_GAMBAR`, `AI_MODEL_SUARA` | Model untuk agen, foto, dan suara |
| `AI_MODEL_CADANGAN` | Model pengganti saat model utama sibuk atau kuotanya habis |
| `AI_MAKS_PANGGILAN`, `AI_MAKS_DETIK` | Batas satu proses agen |
| `AI_MAKS_RUN_AKTIF`, `AI_MAKS_RUN_HARIAN` | Batas proses per pengguna |
| `AI_MODEL_PER_MENIT`, `AI_MODEL_PER_HARI` | Kuota Gemini untuk semua pengguna |
| `MAIL_*` | Pengirim kode OTP. Bawaannya `log`, jadi tidak ada email yang terkirim. |

Aplikasi Flutter hanya punya satu: `API_URL`, diisi lewat `--dart-define`. Jangan pernah menaruh kunci di aplikasi atau di Git.

## Tes

API memakai database terpisah, jadi buat dulu `jala_test`.

```bash
cd api
php artisan test
php vendor/bin/pint --test
```

```bash
cd app
flutter analyze lib test
flutter test
```

## Deploy

Server disiapkan sekali dengan `api/deploy/siapkan-root.sh` (sebagai root). Ganti `DOMAIN` di dalamnya dengan domainmu.

Sesudah itu, `api/deploy/deploy.sh` mengirim commit terakhir folder `api/` ke VPS lewat SSH, memasang dependensi, menjalankan migrasi, lalu memulai ulang layanan `jala-web`, `jala-agen@1`, `jala-agen@2`, dan `jala-jadwal`. Tujuan dan kunci SSH diatur lewat `JALA_VPS` dan `JALA_KUNCI`. Berkas `.env` hanya ada di server.

## Rancangan UI

Prototipe 62 layar ada di `docs/jala-ui/jala-ui-ios-26.html` (buka di browser), daftarnya di `docs/jala-ui/DAFTAR-LAYAR.md`. Aturan utamanya: efek kaca hanya untuk navigasi, sheet, segmented, dan tombol melayang; konten solid tanpa gradasi; target sentuh minimal 44x44.

## Lisensi dan penghargaan

Hak cipta 2026 tim JALA. Kode ini dibuka untuk penilaian Tech League 2026.

| Komponen | Lisensi |
|---|---|
| [Flutter](https://flutter.dev) dan Dart, go_router, flutter_secure_storage, image_picker, record | BSD-3-Clause |
| [Riverpod](https://riverpod.dev), Dio, flutter_svg | MIT |
| [Laravel](https://laravel.com), [laravel/ai](https://github.com/laravel/ai), Sanctum, FrankenPHP | MIT |
| Huruf [Inter](https://github.com/rsms/inter) | SIL Open Font License 1.1 |

Harga acuan berasal dari [Panel Harga Badan Pangan Nasional](https://panelharga.badanpangan.go.id). Agen memakai [Gemini API](https://ai.google.dev) dari Google.

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('alamat', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('nama');
            $table->string('alamat');
            $table->string('patokan')->nullable();
            $table->boolean('utama')->default(false);
            $table->timestamps();
        });

        Schema::create('penjual', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('nama');
            $table->string('lokasi');
            $table->decimal('rating', 2, 1)->nullable();
            $table->unsignedInteger('jumlah_ulasan')->default(0);
            $table->unsignedInteger('jumlah_terjual')->default(0);
            $table->unsignedSmallInteger('balas_menit')->nullable();
            $table->boolean('is_contoh')->default(false);
            $table->timestamps();
        });

        Schema::create('harga_acuan', function (Blueprint $table) {
            $table->id();
            $table->string('komoditas');
            $table->string('satuan', 20);
            $table->unsignedBigInteger('harga');
            $table->string('sumber');
            $table->date('tanggal');
            $table->boolean('is_contoh')->default(false);
            $table->timestamps();
            $table->unique(['komoditas', 'tanggal']);
        });

        Schema::create('produk', function (Blueprint $table) {
            $table->id();
            $table->foreignId('penjual_id')->constrained('penjual')->cascadeOnDelete();
            $table->string('nama');
            $table->string('komoditas')->index();
            $table->string('kategori', 20)->index();
            $table->string('satuan', 20);
            $table->decimal('isi_kg', 8, 2)->default(1);
            $table->unsignedBigInteger('harga');
            $table->decimal('stok', 10, 2)->default(0);
            $table->dateTime('panen_pada');
            $table->date('layak_sampai')->index();
            $table->string('foto')->nullable();
            $table->text('catatan')->nullable();
            $table->decimal('rating', 2, 1)->nullable();
            $table->unsignedInteger('jumlah_ulasan')->default(0);
            $table->unsignedInteger('jumlah_terjual')->default(0);
            $table->boolean('aktif')->default(true);
            $table->boolean('is_contoh')->default(false);
            $table->timestamps();
        });

        Schema::create('keranjang_item', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('produk_id')->constrained('produk')->cascadeOnDelete();
            $table->decimal('jumlah', 10, 2);
            $table->timestamps();
            $table->unique(['user_id', 'produk_id']);
        });
    }

    public function down(): void
    {
        foreach (['keranjang_item', 'produk', 'harga_acuan', 'penjual', 'alamat'] as $tabel) {
            Schema::dropIfExists($tabel);
        }
    }
};

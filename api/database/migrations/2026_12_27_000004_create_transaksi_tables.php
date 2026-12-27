<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pesanan', function (Blueprint $table) {
            $table->id();
            $table->string('kode', 30)->unique();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            // Unik: satu persetujuan tidak pernah menghasilkan dua pesanan.
            $table->foreignUuid('approval_id')->nullable()->unique()->constrained('approvals')->nullOnDelete();
            $table->string('status', 30)->index();
            $table->string('alamat_kirim')->nullable();
            $table->string('kurir', 20)->nullable();
            $table->dateTime('kirim_mulai')->nullable();
            $table->dateTime('kirim_selesai')->nullable();
            $table->unsignedBigInteger('subtotal');
            $table->unsignedBigInteger('ongkir')->default(0);
            $table->unsignedBigInteger('biaya_layanan')->default(0);
            $table->unsignedBigInteger('total');
            $table->unsignedBigInteger('total_acuan');
            $table->string('metode_bayar', 40)->nullable();
            $table->timestamp('bayar_sebelum')->nullable();
            $table->timestamp('dibayar_pada')->nullable();
            $table->timestamp('selesai_pada')->nullable();
            $table->timestamps();
        });

        Schema::create('pesanan_item', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pesanan_id')->constrained('pesanan')->cascadeOnDelete();
            $table->foreignId('produk_id')->constrained('produk')->restrictOnDelete();
            $table->foreignId('penjual_id')->constrained('penjual')->restrictOnDelete();
            $table->string('nama');
            $table->string('satuan', 20);
            $table->decimal('jumlah', 10, 2);
            $table->unsignedBigInteger('harga');
            $table->unsignedBigInteger('harga_acuan');
            $table->unsignedBigInteger('subtotal');
            $table->timestamps();
        });

        Schema::create('pengiriman', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pesanan_id')->constrained('pesanan')->cascadeOnDelete();
            $table->foreignId('penjual_id')->constrained('penjual')->restrictOnDelete();
            $table->string('status', 20);
            $table->string('resi', 40)->nullable();
            $table->timestamp('dikirim_pada')->nullable();
            $table->timestamp('tiba_pada')->nullable();
            $table->timestamps();
            $table->unique(['pesanan_id', 'penjual_id']);
        });

        Schema::create('ulasan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('pesanan_item_id')->unique()->constrained('pesanan_item')->cascadeOnDelete();
            $table->foreignId('produk_id')->constrained('produk')->cascadeOnDelete();
            $table->unsignedTinyInteger('bintang');
            $table->text('isi')->nullable();
            $table->timestamps();
        });

        Schema::create('penawaran', function (Blueprint $table) {
            $table->id();
            $table->foreignId('produk_id')->constrained('produk')->cascadeOnDelete();
            $table->foreignId('pembeli_id')->constrained('users')->cascadeOnDelete();
            $table->decimal('jumlah', 10, 2);
            $table->unsignedBigInteger('harga');
            $table->unsignedBigInteger('harga_balik')->nullable();
            $table->string('status', 20);
            $table->unsignedInteger('pembeli_jumlah_pesanan')->default(0);
            $table->decimal('pembeli_rating', 2, 1)->nullable();
            $table->foreignUuid('approval_id')->nullable()->constrained('approvals')->nullOnDelete();
            $table->timestamp('dijawab_pada')->nullable();
            $table->boolean('is_contoh')->default(false);
            $table->timestamps();
        });

        Schema::create('kasus', function (Blueprint $table) {
            $table->id();
            $table->string('jenis', 30);
            $table->string('judul');
            $table->string('ringkasan');
            $table->string('tingkat', 20);
            $table->string('status', 20);
            $table->foreignId('pelapor_id')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('pesanan_id')->nullable()->constrained('pesanan')->nullOnDelete();
            $table->foreignId('produk_id')->nullable()->constrained('produk')->nullOnDelete();
            $table->json('bukti')->nullable();
            $table->text('ketidakpastian')->nullable();
            $table->boolean('is_contoh')->default(false);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        foreach (['kasus', 'penawaran', 'ulasan', 'pengiriman', 'pesanan_item', 'pesanan'] as $tabel) {
            Schema::dropIfExists($tabel);
        }
    }
};

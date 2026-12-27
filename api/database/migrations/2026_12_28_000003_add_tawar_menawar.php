<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Barang di keranjang yang memakai harga sepakat.
        Schema::table('keranjang_item', fn (Blueprint $table) => $table->foreignId('penawaran_id')->nullable()->constrained('penawaran')->nullOnDelete());
        // Terisi setelah kesepakatan dipakai, supaya harganya hanya berlaku satu kali.
        Schema::table('penawaran', fn (Blueprint $table) => $table->foreignId('pesanan_id')->nullable()->constrained('pesanan')->nullOnDelete());
        // Produk yang sedang dinilai agen penawaran.
        Schema::table('agent_runs', fn (Blueprint $table) => $table->foreignId('produk_id')->nullable()->constrained('produk')->cascadeOnDelete());
    }

    public function down(): void
    {
        Schema::table('agent_runs', fn (Blueprint $table) => $table->dropConstrainedForeignId('produk_id'));
        Schema::table('penawaran', fn (Blueprint $table) => $table->dropConstrainedForeignId('pesanan_id'));
        Schema::table('keranjang_item', fn (Blueprint $table) => $table->dropConstrainedForeignId('penawaran_id'));
    }
};

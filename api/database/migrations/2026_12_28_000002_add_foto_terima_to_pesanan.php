<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Foto bukti saat barang diterima. Disimpan di disk privat.
        Schema::table('pesanan', fn (Blueprint $table) => $table->string('foto_terima')->nullable()->after('selesai_pada'));
    }

    public function down(): void
    {
        Schema::table('pesanan', fn (Blueprint $table) => $table->dropColumn('foto_terima'));
    }
};

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('laporan_konten', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pelapor_id')->constrained('users')->cascadeOnDelete();
            $table->string('jenis', 10); // produk, ulasan, chat
            $table->unsignedBigInteger('konten_id');
            $table->string('alasan', 120);
            $table->string('status', 15)->default('menunggu');
            $table->foreignId('diputus_oleh')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('diputus_pada')->nullable();
            $table->timestamps();
            $table->index(['status', 'jenis', 'konten_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('laporan_konten');
    }
};

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // pengguna_id: pembeli, atau siapa pun yang menghubungi admin. lawan_id: penjual atau admin.
        Schema::create('obrolan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pengguna_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('lawan_id')->constrained('users')->cascadeOnDelete();
            $table->timestamps();
            $table->unique(['pengguna_id', 'lawan_id']);
        });

        Schema::create('pesan_obrolan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('obrolan_id')->constrained('obrolan')->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('isi', 500);
            $table->timestamp('dibaca_pada')->nullable();
            $table->timestamp('disembunyikan_pada')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pesan_obrolan');
        Schema::dropIfExists('obrolan');
    }
};

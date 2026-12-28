<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pengingat_harga', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('komoditas');
            // Harga per kg saat dipasang, atau saat terakhir diberi kabar.
            $table->unsignedBigInteger('harga_saat');
            $table->timestamps();
            $table->unique(['user_id', 'komoditas']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pengingat_harga');
    }
};

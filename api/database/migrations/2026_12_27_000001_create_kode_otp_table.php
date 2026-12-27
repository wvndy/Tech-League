<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('kode_otp', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('kode');
            $table->unsignedTinyInteger('percobaan')->default(0);
            $table->timestamp('kedaluwarsa_pada');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('kode_otp');
    }
};

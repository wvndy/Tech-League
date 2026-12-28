<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('ulasan', function (Blueprint $table) {
            $table->string('label', 120)->nullable();
            $table->timestamp('disembunyikan_pada')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('ulasan', fn (Blueprint $table) => $table->dropColumn(['label', 'disembunyikan_pada']));
    }
};

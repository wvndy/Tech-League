<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pemberitahuan', function (Blueprint $table) {
            $table->string('ikon', 20)->default('bell');
            // Alamat layar di aplikasi yang dibuka saat baris ini diketuk.
            $table->string('tujuan', 80)->nullable();
            $table->timestamp('dibaca_pada')->nullable();
            $table->index(['user_id', 'dibaca_pada']);
        });
    }

    public function down(): void
    {
        Schema::table('pemberitahuan', function (Blueprint $table) {
            $table->dropIndex(['user_id', 'dibaca_pada']);
            $table->dropColumn(['ikon', 'tujuan', 'dibaca_pada']);
        });
    }
};

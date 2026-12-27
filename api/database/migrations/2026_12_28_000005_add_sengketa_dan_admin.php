<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kasus', function (Blueprint $table) {
            $table->string('arahan', 20)->nullable()->after('status');
            // Laporan pembeli. Fotonya di penyimpanan privat.
            $table->text('keluhan')->nullable();
            $table->string('foto')->nullable();
        });
        Schema::table('agent_runs', fn (Blueprint $table) => $table->foreignId('kasus_id')->nullable()->constrained('kasus')->nullOnDelete());

        // Pesan admin untuk penjual, tampil di Beranda toko.
        Schema::create('pemberitahuan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('kasus_id')->nullable()->constrained('kasus')->cascadeOnDelete();
            $table->string('judul');
            $table->string('isi', 500);
            $table->timestamps();
        });

        // Kasus contoh lama hanya teks, tanpa produk atau pesanan. Gantinya ditemukan jala:periksa-kasus.
        DB::table('kasus')->where('is_contoh', true)->whereNull('produk_id')->whereNull('pesanan_id')->delete();
    }

    public function down(): void
    {
        Schema::dropIfExists('pemberitahuan');
        Schema::table('agent_runs', fn (Blueprint $table) => $table->dropConstrainedForeignId('kasus_id'));
        Schema::table('kasus', fn (Blueprint $table) => $table->dropColumn(['arahan', 'keluhan', 'foto']));
    }
};

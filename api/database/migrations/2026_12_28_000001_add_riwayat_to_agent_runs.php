<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('agent_runs', function (Blueprint $table) {
            // Pertanyaan agen yang sudah dijawab pengguna, berurutan.
            $table->json('riwayat')->nullable()->after('pertanyaan');
            // Model yang terakhir dipakai, bisa model utama atau cadangan.
            $table->string('model', 60)->nullable()->after('riwayat');
        });
    }

    public function down(): void
    {
        Schema::table('agent_runs', fn (Blueprint $table) => $table->dropColumn(['riwayat', 'model']));
    }
};

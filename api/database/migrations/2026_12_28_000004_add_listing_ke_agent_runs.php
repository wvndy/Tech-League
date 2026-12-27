<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Letak berkas di penyimpanan privat. Hanya dipakai agen listing.
        Schema::table('agent_runs', function (Blueprint $table) {
            $table->string('foto')->nullable();
            $table->string('suara')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('agent_runs', fn (Blueprint $table) => $table->dropColumn(['foto', 'suara']));
    }
};

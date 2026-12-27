<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('agent_runs', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('jenis', 20);
            $table->text('masukan');
            $table->string('status', 30);
            $table->string('conversation_id', 36)->nullable();
            $table->json('pertanyaan')->nullable();
            $table->text('jawaban_agen')->nullable();
            $table->string('alasan_gagal')->nullable();
            $table->unsignedTinyInteger('panggilan_model')->default(0);
            $table->unsignedInteger('durasi_ms')->default(0);
            $table->timestamps();
            $table->index(['user_id', 'status']);
            $table->index(['user_id', 'created_at']);
        });

        Schema::create('agent_steps', function (Blueprint $table) {
            $table->id();
            $table->foreignUuid('agent_run_id')->constrained('agent_runs')->cascadeOnDelete();
            $table->string('panggilan_id')->nullable();
            $table->string('tool', 60);
            $table->json('argumen')->nullable();
            $table->string('ringkasan', 500)->nullable();
            $table->string('status', 20);
            $table->unsignedInteger('durasi_ms')->nullable();
            $table->timestamps();
        });

        Schema::create('approvals', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('agent_run_id')->constrained('agent_runs')->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('aksi', 40);
            $table->json('payload');
            $table->string('status', 20);
            $table->foreignId('pemutus_id')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('diputus_pada')->nullable();
            $table->timestamps();
        });

        Schema::create('audit_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('pelaku', 20);
            $table->string('aksi', 60)->index();
            $table->string('keterangan');
            $table->string('subjek_tipe', 40)->nullable();
            $table->string('subjek_id', 36)->nullable();
            $table->json('data')->nullable();
            $table->timestamp('created_at')->useCurrent()->index();
        });
    }

    public function down(): void
    {
        foreach (['audit_logs', 'approvals', 'agent_steps', 'agent_runs'] as $tabel) {
            Schema::dropIfExists($tabel);
        }
    }
};

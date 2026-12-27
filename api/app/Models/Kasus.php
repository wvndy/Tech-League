<?php

namespace App\Models;

use App\Enums\JenisKasus;
use App\Enums\StatusApproval;
use App\Enums\StatusKasus;
use App\Enums\StatusRun;
use App\Enums\Tindakan;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Kasus extends Model
{
    public const ALASAN_LAPOR = ['Tidak segar', 'Rusak', 'Berat kurang', 'Salah barang'];

    protected $table = 'kasus';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'jenis' => JenisKasus::class,
            'status' => StatusKasus::class,
            'is_contoh' => 'boolean',
        ];
    }

    public function pesanan(): BelongsTo
    {
        return $this->belongsTo(Pesanan::class);
    }

    public function produk(): BelongsTo
    {
        return $this->belongsTo(Produk::class);
    }

    public function runs(): HasMany
    {
        return $this->hasMany(AgentRun::class);
    }

    /** Menutup usulan agen yang masih menunggu. Tercatat disetujui hanya jika admin memilih tindakan yang sama. */
    public function tutupUsulan(?User $admin, ?Tindakan $setuju = null): void
    {
        foreach ($this->runs()->where('status', StatusRun::MenungguPersetujuan)->get() as $run) {
            $sama = false;
            foreach ($run->approvals()->where('status', StatusApproval::Menunggu)->get() as $a) {
                $sama = $setuju && in_array($setuju->value, array_column($a->payload['item'], 'kode'), true);
                $a->update(['status' => $sama ? StatusApproval::Disetujui : StatusApproval::Ditolak, 'pemutus_id' => $admin?->id, 'diputus_pada' => now()]);
            }
            $run->update(['status' => $sama ? StatusRun::Disetujui : StatusRun::Ditolak]);
        }
    }
}

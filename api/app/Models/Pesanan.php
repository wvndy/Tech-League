<?php

namespace App\Models;

use App\Enums\JenisKasus;
use App\Enums\Kurir;
use App\Enums\MetodeBayar;
use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Str;

class Pesanan extends Model
{
    public const BATAS_BAYAR_MENIT = 30;

    protected $table = 'pesanan';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'status' => StatusPesanan::class,
            'kurir' => Kurir::class,
            'metode_bayar' => MetodeBayar::class,
            'kirim_mulai' => 'datetime',
            'kirim_selesai' => 'datetime',
            'subtotal' => 'integer',
            'ongkir' => 'integer',
            'biaya_layanan' => 'integer',
            'total' => 'integer',
            'total_acuan' => 'integer',
            'bayar_sebelum' => 'datetime',
            'dibayar_pada' => 'datetime',
            'selesai_pada' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function approval(): BelongsTo
    {
        return $this->belongsTo(Approval::class);
    }

    public function item(): HasMany
    {
        return $this->hasMany(PesananItem::class);
    }

    /** Laporan masalah dari pembeli, paling banyak satu. */
    public function laporan(): HasOne
    {
        return $this->hasOne(Kasus::class)->where('jenis', JenisKasus::Sengketa);
    }

    public function pengiriman(): HasMany
    {
        return $this->hasMany(Pengiriman::class);
    }

    /**
     * Simpan pesanan dari rencana yang sudah diperiksa RencanaPesanan. Dipanggil di
     * dalam transaksi, setelah pengguna menyetujui. Stok dipesan sampai batas bayar.
     */
    public static function buat(User $user, array $rencana, ?Approval $approval = null): self
    {
        $pesanan = $user->pesanan()->create([
            'kode' => 'JLA-'.now()->format('dm').'-'.Str::upper(Str::random(6)),
            'approval_id' => $approval?->id,
            'status' => StatusPesanan::MenungguPembayaran,
            'alamat_kirim' => $user->alamat()->where('utama', true)->value('alamat'),
            'bayar_sebelum' => now()->addMinutes(self::BATAS_BAYAR_MENIT),
            ...collect($rencana)->only(['kurir', 'kirim_mulai', 'kirim_selesai', 'subtotal', 'ongkir', 'biaya_layanan', 'total', 'total_acuan']),
        ]);
        foreach ($rencana['item'] as $item) {
            $pesanan->item()->create(collect($item)->except('komoditas')->all());
            Produk::whereKey($item['produk_id'])->decrement('stok', $item['jumlah']);
        }
        foreach (array_unique(array_column($rencana['item'], 'penjual_id')) as $penjual) {
            $pesanan->pengiriman()->create(['penjual_id' => $penjual, 'status' => StatusPengiriman::Menunggu]);
        }

        return $pesanan;
    }
}

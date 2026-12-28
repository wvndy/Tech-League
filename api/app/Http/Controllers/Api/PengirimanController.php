<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Http\Resources\PengirimanResource;
use App\Models\AuditLog;
use App\Models\Pemberitahuan;
use App\Models\Pengiriman;
use App\Models\Pesanan;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

/** Pesanan masuk dari sisi penjual. Hanya yang sudah dibayar. */
class PengirimanController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $terkirim = $request->validate(['status' => ['required', 'in:perlu,terkirim']])['status'] === 'terkirim';

        return PengirimanResource::collection(
            Pengiriman::untukToko($request->user())
                ->when($terkirim, fn ($q) => $q->where('status', StatusPengiriman::Tiba)->latest('tiba_pada'))
                ->when(! $terkirim, fn ($q) => $q->belumSampai()->oldest('id'))
                ->with(PengirimanResource::RELASI)->limit(50)->get(),
        );
    }

    public function show(Pengiriman $pengiriman): PengirimanResource
    {
        Gate::authorize('update', $pengiriman);
        abort_unless($pengiriman->pesanan->dibayar_pada !== null, 404);

        return new PengirimanResource($pengiriman->load(PengirimanResource::RELASI));
    }

    /** Penjual berangkat mengantar. */
    public function kirim(Request $request, Pengiriman $pengiriman): PengirimanResource
    {
        return $this->ubah($pengiriman, function (Pesanan $pesanan, Pengiriman $kiriman) use ($request) {
            abort_unless(
                $kiriman->status === StatusPengiriman::Menunggu && in_array($pesanan->status, [StatusPesanan::Dibayar, StatusPesanan::Diproses], true),
                409, 'Pesanan ini sudah diantar atau tidak bisa diantar lagi.',
            );
            $kiriman->update(['status' => StatusPengiriman::Dikirim, 'dikirim_pada' => now()]);
            AuditLog::catat($request->user(), 'pengiriman.dikirim', "Penjual berangkat mengantar {$pesanan->kode}", $kiriman);
            Pemberitahuan::untuk($pesanan->user_id, 'Pesananmu di jalan', "{$kiriman->penjual->nama} sedang mengantar {$pesanan->kode}.", 'truck', "/pesanan/{$pesanan->id}");
        });
    }

    /** Barang sudah diserahkan. Pembeli baru bisa memeriksa setelah semua penjual sampai. */
    public function tiba(Request $request, Pengiriman $pengiriman): PengirimanResource
    {
        return $this->ubah($pengiriman, function (Pesanan $pesanan, Pengiriman $kiriman) use ($request) {
            abort_unless(
                $kiriman->status === StatusPengiriman::Dikirim && in_array($pesanan->status, [StatusPesanan::Diproses, StatusPesanan::Dikirim], true),
                409, 'Tandai berangkat dulu, atau pesanan ini sudah sampai.',
            );
            $kiriman->update(['status' => StatusPengiriman::Tiba, 'tiba_pada' => now()]);
            AuditLog::catat($request->user(), 'pengiriman.tiba', "Penjual sampai mengantar {$pesanan->kode}", $kiriman);
            Pemberitahuan::untuk($pesanan->user_id, 'Barangmu sudah sampai', "Dari {$kiriman->penjual->nama}, pesanan {$pesanan->kode}. Periksa sebelum konfirmasi.", 'check', "/pesanan/{$pesanan->id}");
        });
    }

    /** Pesanan dikunci lebih dulu, karena beberapa penjual bisa mengubah statusnya bersamaan. */
    private function ubah(Pengiriman $pengiriman, callable $kerja): PengirimanResource
    {
        Gate::authorize('update', $pengiriman);

        DB::transaction(function () use ($pengiriman, $kerja) {
            $pesanan = Pesanan::lockForUpdate()->findOrFail($pengiriman->pesanan_id);
            $kerja($pesanan, $pesanan->pengiriman()->findOrFail($pengiriman->id));

            $status = $pesanan->pengiriman()->pluck('status');
            $pesanan->update(['status' => match (true) {
                $status->every(fn (StatusPengiriman $s) => $s === StatusPengiriman::Tiba) => StatusPesanan::Tiba,
                ! $status->contains(StatusPengiriman::Menunggu) => StatusPesanan::Dikirim,
                default => StatusPesanan::Diproses,
            }]);
        });

        return new PengirimanResource($pengiriman->refresh()->load(PengirimanResource::RELASI));
    }
}

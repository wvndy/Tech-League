<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Http\Resources\PengirimanResource;
use App\Models\AuditLog;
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
                ->when($terkirim, fn ($q) => $q->where('status', '!=', StatusPengiriman::Menunggu)->latest('dikirim_pada'))
                ->when(! $terkirim, fn ($q) => $q->where('status', StatusPengiriman::Menunggu)->oldest('id'))
                ->with(PengirimanResource::RELASI)->limit(50)->get(),
        );
    }

    public function show(Pengiriman $pengiriman): PengirimanResource
    {
        Gate::authorize('update', $pengiriman);
        abort_unless($pengiriman->pesanan->dibayar_pada !== null, 404);

        return new PengirimanResource($pengiriman->load(PengirimanResource::RELASI));
    }

    public function kirim(Request $request, Pengiriman $pengiriman): PengirimanResource
    {
        Gate::authorize('update', $pengiriman);
        $resi = $request->validate(
            ['resi' => ['required', 'string', 'min:8', 'max:40', 'regex:/^[A-Za-z0-9-]+$/']],
            ['resi.*' => 'Nomor resi minimal 8 karakter, hanya huruf, angka, dan tanda hubung.'],
        )['resi'];

        DB::transaction(function () use ($request, $pengiriman, $resi) {
            // Pesanan dikunci lebih dulu, karena beberapa penjual bisa mengirim bersamaan.
            $pesanan = Pesanan::lockForUpdate()->findOrFail($pengiriman->pesanan_id);
            $kiriman = $pesanan->pengiriman()->findOrFail($pengiriman->id);
            abort_unless(
                $kiriman->status === StatusPengiriman::Menunggu && in_array($pesanan->status, [StatusPesanan::Dibayar, StatusPesanan::Diproses], true),
                409, 'Pesanan ini sudah dikirim atau tidak bisa dikirim lagi.',
            );
            $kiriman->update(['status' => StatusPengiriman::Dikirim, 'resi' => strtoupper($resi), 'dikirim_pada' => now()]);
            $masihAda = $pesanan->pengiriman()->where('status', StatusPengiriman::Menunggu)->exists();
            $pesanan->update(['status' => $masihAda ? StatusPesanan::Diproses : StatusPesanan::Dikirim]);
            AuditLog::catat($request->user(), 'pengiriman.dikirim', "Resi {$kiriman->resi} untuk {$pesanan->kode}", $kiriman);
        });

        return new PengirimanResource($pengiriman->refresh()->load(PengirimanResource::RELASI));
    }
}

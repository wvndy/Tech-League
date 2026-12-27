<?php

namespace App\Http\Controllers\Api;

use App\Ai\Tools\UsulkanPesanan;
use App\Enums\StatusApproval;
use App\Enums\StatusPengiriman;
use App\Enums\StatusPesanan;
use App\Enums\StatusRun;
use App\Exceptions\RencanaDitolak;
use App\Http\Controllers\Controller;
use App\Http\Resources\AgentRunResource;
use App\Models\Approval;
use App\Models\AuditLog;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use App\Support\RencanaPesanan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Str;

/** Satu-satunya jalan dari draf agen menjadi pesanan. */
class ApprovalController extends Controller
{
    private const BATAS_BAYAR_MENIT = 30;

    public function setujui(Request $request, Approval $approval): JsonResponse
    {
        Gate::authorize('update', $approval);
        // Total yang dilihat pengguna. Hanya untuk dicocokkan, tidak pernah dipakai menghitung.
        $dilihat = $request->validate(['total' => ['required', 'integer']])['total'];

        $masalah = DB::transaction(function () use ($request, $approval, $dilihat): ?string {
            $approval = Approval::lockForUpdate()->findOrFail($approval->id);
            if ($approval->status === StatusApproval::Disetujui) {
                return null;
            }
            $run = $approval->run()->lockForUpdate()->firstOrFail();
            abort_unless(
                $approval->status === StatusApproval::Menunggu && $approval->aksi === UsulkanPesanan::AKSI && $run->status === StatusRun::MenungguPersetujuan,
                409, 'Draf ini sudah tidak berlaku.',
            );

            $lama = $approval->payload;
            try {
                $baru = RencanaPesanan::susun($lama['item'], $lama['tanggal'], $lama['slot'], kunci: true);
            } catch (RencanaDitolak $e) {
                return $e->getMessage().' Tekan Ubah supaya agen menyusun ulang.';
            }

            if ($this->biaya($baru) !== $this->biaya($lama)) {
                $approval->update(['payload' => $baru]);

                return 'Harga berubah sejak draf dibuat. Draf sudah diperbarui, periksa lagi sebelum menyetujui.';
            }
            if ($dilihat !== $lama['total']) {
                return 'Draf sudah diperbarui. Periksa lagi sebelum menyetujui.';
            }

            $pesanan = $this->buatPesanan($request->user(), $approval, $baru);
            $approval->update(['status' => StatusApproval::Disetujui, 'pemutus_id' => $request->user()->id, 'diputus_pada' => now()]);
            $run->update(['status' => StatusRun::Disetujui]);
            AuditLog::catat($request->user(), 'approval.disetujui', "Draf disetujui menjadi pesanan {$pesanan->kode}", $approval, ['pesanan_id' => $pesanan->id, 'total' => $pesanan->total]);

            return null;
        });

        return $this->jawab($approval, $masalah);
    }

    public function tolak(Request $request, Approval $approval): JsonResponse
    {
        Gate::authorize('update', $approval);

        DB::transaction(function () use ($request, $approval) {
            $approval = Approval::lockForUpdate()->findOrFail($approval->id);
            abort_if($approval->status === StatusApproval::Disetujui, 409, 'Draf ini sudah menjadi pesanan.');
            if ($approval->status === StatusApproval::Menunggu) {
                $approval->update(['status' => StatusApproval::Ditolak, 'pemutus_id' => $request->user()->id, 'diputus_pada' => now()]);
                $approval->run()->update(['status' => StatusRun::Ditolak]);
                AuditLog::catat($request->user(), 'approval.ditolak', 'Draf ditolak pengguna', $approval);
            }
        });

        return $this->jawab($approval);
    }

    private function jawab(Approval $approval, ?string $masalah = null): JsonResponse
    {
        $run = new AgentRunResource($approval->run()->with(AgentRunResource::RELASI)->firstOrFail());

        return response()->json(['message' => $masalah, 'data' => $run], $masalah ? 409 : 200);
    }

    /** Semua angka yang dilihat pengguna, selain harga acuan. */
    private function biaya(array $rencana): array
    {
        return [
            collect($rencana['item'])->pluck('harga', 'produk_id')->sortKeys()->all(),
            $rencana['subtotal'], $rencana['ongkir'], $rencana['biaya_layanan'], $rencana['total'],
        ];
    }

    private function buatPesanan(User $user, Approval $approval, array $rencana): Pesanan
    {
        $pesanan = $user->pesanan()->create([
            'kode' => 'JLA-'.now()->format('dm').'-'.Str::upper(Str::random(6)),
            'approval_id' => $approval->id,
            'status' => StatusPesanan::MenungguPembayaran,
            'alamat_kirim' => $user->alamat()->where('utama', true)->value('alamat'),
            'bayar_sebelum' => now()->addMinutes(self::BATAS_BAYAR_MENIT),
            ...collect($rencana)->only(['kurir', 'kirim_mulai', 'kirim_selesai', 'subtotal', 'ongkir', 'biaya_layanan', 'total', 'total_acuan']),
        ]);
        foreach ($rencana['item'] as $item) {
            $pesanan->item()->create(collect($item)->except('komoditas')->all());
            // Stok dipesan sekarang, dan kembali jika pesanan tidak dibayar.
            Produk::whereKey($item['produk_id'])->decrement('stok', $item['jumlah']);
        }
        foreach (array_unique(array_column($rencana['item'], 'penjual_id')) as $penjual) {
            $pesanan->pengiriman()->create(['penjual_id' => $penjual, 'status' => StatusPengiriman::Menunggu]);
        }

        return $pesanan;
    }
}

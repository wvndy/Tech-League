<?php

namespace App\Http\Controllers\Api;

use App\Ai\Tools\UsulkanJawaban;
use App\Ai\Tools\UsulkanPesanan;
use App\Enums\StatusApproval;
use App\Enums\StatusRun;
use App\Exceptions\RencanaDitolak;
use App\Http\Controllers\Controller;
use App\Http\Resources\AgentRunResource;
use App\Models\AgentRun;
use App\Models\Approval;
use App\Models\AuditLog;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use App\Support\JawabanPenawaran;
use App\Support\RencanaPesanan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

/** Satu-satunya jalan dari usulan agen menjadi pesanan atau jawaban penawaran. */
class ApprovalController extends Controller
{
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
            abort_unless($approval->status === StatusApproval::Menunggu && $run->status === StatusRun::MenungguPersetujuan, 409, 'Draf ini sudah tidak berlaku.');

            $masalah = match ($approval->aksi) {
                UsulkanPesanan::AKSI => $this->buatPesanan($request->user(), $approval, $dilihat),
                UsulkanJawaban::AKSI => $this->kirimJawaban($request->user(), $approval, $run, $dilihat),
            };
            if ($masalah === null) {
                $approval->update(['status' => StatusApproval::Disetujui, 'pemutus_id' => $request->user()->id, 'diputus_pada' => now()]);
                $run->update(['status' => StatusRun::Disetujui]);
            }

            return $masalah;
        });

        return $this->jawab($approval, $masalah);
    }

    public function tolak(Request $request, Approval $approval): JsonResponse
    {
        Gate::authorize('update', $approval);

        DB::transaction(function () use ($request, $approval) {
            $approval = Approval::lockForUpdate()->findOrFail($approval->id);
            abort_if($approval->status === StatusApproval::Disetujui, 409, 'Draf ini sudah disetujui.');
            if ($approval->status === StatusApproval::Menunggu) {
                $approval->update(['status' => StatusApproval::Ditolak, 'pemutus_id' => $request->user()->id, 'diputus_pada' => now()]);
                $approval->run()->update(['status' => StatusRun::Ditolak]);
                AuditLog::catat($request->user(), 'approval.ditolak', 'Draf ditolak pengguna', $approval);
            }
        });

        return $this->jawab($approval);
    }

    /** Penjual mengubah satu jawaban di rekomendasi. Belum ada yang terkirim ke pembeli. */
    public function ubahJawaban(Request $request, Approval $approval): JsonResponse
    {
        Gate::authorize('update', $approval);
        $baru = $request->validate([
            'penawaran_id' => ['required', 'integer'],
            ...PenawaranPenjualController::ATURAN_JAWABAN,
        ]);

        $masalah = DB::transaction(function () use ($approval, $baru): ?string {
            $approval = Approval::lockForUpdate()->findOrFail($approval->id);
            abort_unless($approval->status === StatusApproval::Menunggu && $approval->aksi === UsulkanJawaban::AKSI, 409, 'Rekomendasi ini sudah tidak berlaku.');
            $jawaban = collect($approval->payload['item'])->map(fn (array $i) => $i['penawaran_id'] === $baru['penawaran_id'] ? [...$baru, 'alasan' => 'Diputuskan olehmu'] : $i);
            try {
                $approval->update(['payload' => JawabanPenawaran::susun($approval->run->produk, $jawaban->all())]);
            } catch (RencanaDitolak $e) {
                return $e->getMessage();
            }

            return null;
        });

        return $this->jawab($approval, $masalah);
    }

    /** @return ?string alasan draf belum bisa dieksekusi */
    private function buatPesanan(User $user, Approval $approval, int $dilihat): ?string
    {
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

        $pesanan = Pesanan::buat($user, $baru, $approval);
        AuditLog::catat($user, 'approval.disetujui', "Draf disetujui menjadi pesanan {$pesanan->kode}", $approval, ['pesanan_id' => $pesanan->id, 'total' => $pesanan->total]);

        return null;
    }

    /** @return ?string alasan jawaban belum bisa dikirim */
    private function kirimJawaban(User $user, Approval $approval, AgentRun $run, int $dilihat): ?string
    {
        $produk = Produk::lockForUpdate()->findOrFail($run->produk_id);
        Gate::authorize('update', $produk);
        if ($dilihat !== $approval->payload['hasil']) {
            return 'Rekomendasi sudah berubah. Periksa lagi sebelum menyetujui.';
        }
        try {
            $rencana = JawabanPenawaran::susun($produk, $approval->payload['item']);
        } catch (RencanaDitolak $e) {
            return $e->getMessage().' Ubah jawabannya atau minta agen menilai ulang.';
        }

        JawabanPenawaran::kirim($rencana, $user, $approval->id);
        AuditLog::catat($user, 'approval.disetujui', 'Rekomendasi disetujui dan jawaban dikirim', $approval, ['hasil' => $rencana['hasil']]);

        return null;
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
}

<?php

namespace App\Http\Controllers\Api;

use App\Ai\Tools\UsulkanTindakan;
use App\Enums\StatusApproval;
use App\Enums\StatusKasus;
use App\Enums\StatusRun;
use App\Enums\Tindakan;
use App\Exceptions\RencanaDitolak;
use App\Http\Controllers\Controller;
use App\Http\Resources\KasusResource;
use App\Models\Approval;
use App\Models\AuditLog;
use App\Models\Kasus;
use App\Models\User;
use App\Support\PelaksanaTindakan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/** Usulan agen yang sudah diarahkan admin, dan catatan semua yang terjadi. */
class TindakanController extends Controller
{
    private const PELAKU = ['admin' => 'Admin', 'sistem' => 'Sistem', 'pembeli' => 'Pembeli', 'petani' => 'Petani', 'nelayan' => 'Nelayan', 'koperasi' => 'Koperasi'];

    public function index(): JsonResponse
    {
        return response()->json(['data' => self::menunggu()->map(fn (Approval $a) => [
            'kasus' => ['id' => $a->run->kasus->id, 'judul' => $a->run->kasus->judul, 'ringkasan' => $a->run->kasus->ringkasan],
            'tindakan' => KasusResource::tindakan($a),
        ])->values()]);
    }

    /** Hanya yang dipilih yang dijalankan. Tindakan berisiko ditolak jika belum dikonfirmasi terpisah. */
    public function jalankan(Request $request): JsonResponse
    {
        $data = $request->validate([
            'pilih' => ['required', 'array', 'min:1', 'max:50'],
            'pilih.*' => ['string', 'distinct'],
            'konfirmasi' => ['present', 'array'],
            'konfirmasi.*' => ['string'],
        ]);

        DB::transaction(function () use ($request, $data) {
            $pilih = collect($data['pilih'])->map(function (string $id) {
                [$approval, $kode] = array_pad(explode(':', $id, 2), 2, '');

                return ['id' => $id, 'approval' => $approval, 'tindakan' => Tindakan::tryFrom($kode)];
            });
            foreach ($pilih->groupBy('approval')->sortKeys() as $id => $daftar) {
                $this->jalankanSatu((string) $id, $daftar, $data['konfirmasi'], $request->user());
            }
        }, 3);

        return $this->index();
    }

    public function audit(Request $request): JsonResponse
    {
        $pelaku = $request->validate(['pelaku' => ['nullable', 'in:semua,agen,admin,sistem']])['pelaku'] ?? 'semua';
        $catatan = AuditLog::where('created_at', '>=', today())
            ->when($pelaku === 'agen', fn ($q) => $q->where('aksi', 'like', 'agen.%'))
            ->when($pelaku === 'admin', fn ($q) => $q->where('pelaku', 'admin'))
            ->when($pelaku === 'sistem', fn ($q) => $q->where('pelaku', 'sistem')->where('aksi', 'not like', 'agen.%'))
            ->latest('id')->limit(100)->get();

        return response()->json([
            'tanggal' => today()->translatedFormat('l j F'),
            'data' => $catatan->map(fn (AuditLog $a) => [
                'id' => $a->id,
                'teks' => $a->keterangan,
                'pelaku' => str_starts_with($a->aksi, 'agen.') ? 'Agen' : self::PELAKU[$a->pelaku] ?? $a->pelaku,
                'jam' => $a->created_at->format('H.i'),
            ]),
        ]);
    }

    /** @return Collection<int, Approval> */
    public static function menunggu(): Collection
    {
        return Approval::where('aksi', UsulkanTindakan::AKSI)->where('status', StatusApproval::Menunggu)
            ->whereHas('run.kasus', fn ($q) => $q->where('status', StatusKasus::Diproses)->where('arahan', 'tindak'))
            ->with('run.kasus')->oldest()->get();
    }

    private function jalankanSatu(string $id, Collection $pilih, array $konfirmasi, User $admin): void
    {
        $kasusId = Approval::with('run')->find($id)?->run->kasus_id;
        // Kasus dikunci lebih dulu, urutannya sama dengan putusan dan pemeriksaan terjadwal.
        $kasus = Kasus::lockForUpdate()->find($kasusId);
        $approval = Approval::lockForUpdate()->find($id);
        abort_unless(
            $kasus && $approval->aksi === UsulkanTindakan::AKSI && $approval->status === StatusApproval::Menunggu && $kasus->status === StatusKasus::Diproses && $kasus->arahan === 'tindak',
            409, 'Sebagian tindakan sudah tidak berlaku. Muat ulang daftarnya.',
        );
        $usulan = array_column($approval->payload['item'], 'kode');

        // Yang berisiko dijalankan terakhir: produk harus masih aktif saat penjualnya dikirimi pesan.
        foreach ($pilih->sortBy(fn ($p) => $p['tindakan']?->berisiko()) as ['id' => $kunci, 'tindakan' => $tindakan]) {
            abort_unless($tindakan && in_array($tindakan->value, $usulan, true), 422, 'Tindakan ini tidak diusulkan agen.');
            abort_if($tindakan->berisiko() && ! in_array($kunci, $konfirmasi, true), 422, "\"{$tindakan->judul()}\" berisiko dan belum dikonfirmasi.");
            try {
                PelaksanaTindakan::jalankan($kasus, $tindakan, $admin);
            } catch (RencanaDitolak $e) {
                abort(409, "{$kasus->judul}: {$e->getMessage()} Tidak ada tindakan yang dijalankan.");
            }
        }

        $approval->update(['status' => StatusApproval::Disetujui, 'pemutus_id' => $admin->id, 'diputus_pada' => now()]);
        $approval->run->update(['status' => StatusRun::Disetujui]);
        $kasus->update(['status' => StatusKasus::Selesai]);
    }
}

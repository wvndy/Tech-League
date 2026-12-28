<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\LaporanKonten;
use App\Models\Pemberitahuan;
use App\Models\PesanObrolan;
use App\Models\Produk;
use App\Models\Ulasan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/** Antrean konten yang dilaporkan pengguna. */
class ModerasiController extends Controller
{
    public function index(): JsonResponse
    {
        $menunggu = LaporanKonten::where('status', 'menunggu')->oldest('id')->get();
        $susun = fn (string $jenis) => $menunggu->where('jenis', $jenis)->groupBy('konten_id')->map(fn ($laporan, $id) => [
            'id' => (int) $id,
            'alasan' => $laporan->last()->alasan,
            'pelapor' => $laporan->count(),
            'isi' => $this->isi($jenis, (int) $id),
        ])->values();

        return response()->json(['produk' => $susun('produk'), 'ulasan' => $susun('ulasan'), 'chat' => $susun('chat')]);
    }

    public function putus(Request $request): JsonResponse
    {
        $data = $request->validate([
            'jenis' => ['required', Rule::in(array_keys(LaporanKonten::ALASAN))],
            'id' => ['required', 'integer'],
            'keputusan' => ['required', 'in:biarkan,sembunyikan'],
        ]);
        $admin = $request->user();

        DB::transaction(function () use ($data, $admin) {
            $laporan = LaporanKonten::where('status', 'menunggu')->where('jenis', $data['jenis'])->where('konten_id', $data['id'])->lockForUpdate()->get();
            abort_if($laporan->isEmpty(), 409, 'Laporan ini sudah diputuskan.');

            $sembunyikan = $data['keputusan'] === 'sembunyikan';
            if ($sembunyikan) {
                $this->sembunyikan($data['jenis'], $data['id'], $laporan->last()->alasan);
            }
            LaporanKonten::whereKey($laporan->modelKeys())->update([
                'status' => $sembunyikan ? 'disembunyikan' : 'dibiarkan', 'diputus_oleh' => $admin->id, 'diputus_pada' => now(),
            ]);
            AuditLog::catat($admin, 'moderasi.'.$data['keputusan'], ($sembunyikan ? 'Menyembunyikan ' : 'Membiarkan ')."{$data['jenis']} #{$data['id']}: {$laporan->last()->alasan}");
        });

        return $this->index();
    }

    private function isi(string $jenis, int $id): string
    {
        return match ($jenis) {
            'produk' => ($p = Produk::with('penjual')->find($id)) ? "{$p->nama}, {$p->penjual->nama}" : 'Listing sudah tidak ada',
            'ulasan' => ($u = Ulasan::with('user:id,name')->find($id)) ? Str::limit("{$u->bintang} bintang, {$u->user->name}: ".($u->isi ?? $u->label ?? 'tanpa cerita'), 140) : 'Ulasan sudah tidak ada',
            'chat' => ($m = PesanObrolan::with('user:id,name')->find($id)) ? Str::limit("{$m->user->name}: {$m->isi}", 140) : 'Pesan sudah tidak ada',
        };
    }

    /** Pemiliknya diberi tahu alasannya. */
    private function sembunyikan(string $jenis, int $id, string $alasan): void
    {
        [$pemilik, $apa] = match ($jenis) {
            'produk' => (function () use ($id) {
                $p = Produk::with('penjual')->findOrFail($id);
                $p->update(['aktif' => false]);

                return [$p->penjual->user_id, "Listing {$p->nama}"];
            })(),
            'ulasan' => (function () use ($id) {
                $u = Ulasan::findOrFail($id);
                $u->update(['disembunyikan_pada' => now()]);

                return [$u->user_id, 'Ulasanmu'];
            })(),
            'chat' => (function () use ($id) {
                $m = PesanObrolan::findOrFail($id);
                $m->update(['disembunyikan_pada' => now()]);

                return [$m->user_id, 'Pesan chatmu'];
            })(),
        };
        Pemberitahuan::untuk($pemilik, "{$apa} disembunyikan", "Alasan: {$alasan}. Hubungi admin kalau menurutmu keliru.", 'shield', '/bantuan');
    }
}

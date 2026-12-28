<?php

namespace App\Http\Controllers\Api;

use App\Enums\Peran;
use App\Http\Controllers\Controller;
use App\Models\Obrolan;
use App\Models\Pemberitahuan;
use App\Models\Penjual;
use App\Models\Pesanan;
use App\Models\PesanObrolan;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

/** Chat antara dua akun. Hanya kedua pesertanya yang bisa membaca dan menulis. */
class ObrolanController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $saya = $request->user()->id;
        $daftar = Obrolan::where(fn ($q) => $q->where('pengguna_id', $saya)->orWhere('lawan_id', $saya))
            ->whereHas('pesan')
            ->with(['pengguna.penjual', 'lawan.penjual'])
            ->withCount(['pesan as baru' => fn ($q) => $q->where('user_id', '!=', $saya)->whereNull('dibaca_pada')])
            ->latest('updated_at')->limit(50)->get();

        return response()->json(['data' => $daftar->map(function (Obrolan $o) use ($saya) {
            $terakhir = $o->pesan()->latest('id')->first();

            return [
                'id' => $o->id,
                'nama' => Obrolan::nama($o->pengguna_id === $saya ? $o->lawan : $o->pengguna),
                'terakhir' => $terakhir->disembunyikan_pada ? 'Pesan disembunyikan' : Str::limit($terakhir->isi, 60),
                'waktu' => $terakhir->created_at->isToday() ? $terakhir->created_at->format('H.i') : $terakhir->created_at->translatedFormat('j M'),
                'baru' => $o->baru,
            ];
        })]);
    }

    /**
     * Membuka obrolan yang sudah ada atau membuatnya. Pembeli memilih penjual, penjual memilih pesanan
     * yang memuat barangnya, dan siapa pun selain admin bisa menghubungi admin.
     */
    public function buka(Request $request): JsonResponse
    {
        $data = $request->validate([
            'penjual_id' => ['nullable', 'integer'],
            'pesanan_id' => ['nullable', 'integer'],
            'admin' => ['nullable', 'boolean'],
        ]);
        $saya = $request->user();

        [$pengguna, $lawan] = match (true) {
            ($data['admin'] ?? false) && $saya->peran !== Peran::Admin => [$saya->id, User::where('peran', Peran::Admin)->orderBy('id')->value('id')],
            isset($data['penjual_id']) && $saya->peran === Peran::Pembeli => [$saya->id, Penjual::findOrFail($data['penjual_id'])->user_id],
            isset($data['pesanan_id']) && $saya->peran->penjual() => [
                Pesanan::whereKey($data['pesanan_id'])->whereNotNull('dibayar_pada')
                    ->whereHas('pengiriman.penjual', fn ($q) => $q->where('user_id', $saya->id))
                    ->firstOrFail()->user_id,
                $saya->id,
            ],
            default => abort(403, 'Kamu tidak bisa membuka obrolan ini.'),
        };
        abort_if($lawan === null, 404, 'Admin belum tersedia.');

        return response()->json(['id' => Obrolan::firstOrCreate(['pengguna_id' => $pengguna, 'lawan_id' => $lawan])->id], 201);
    }

    public function show(Request $request, Obrolan $obrolan): JsonResponse
    {
        $this->peserta($request->user(), $obrolan);
        $obrolan->pesan()->where('user_id', '!=', $request->user()->id)->whereNull('dibaca_pada')->update(['dibaca_pada' => now()]);

        return $this->isi($request->user(), $obrolan);
    }

    public function kirim(Request $request, Obrolan $obrolan): JsonResponse
    {
        $saya = $request->user();
        $this->peserta($saya, $obrolan);
        $data = $request->validate(['isi' => ['required', 'string', 'max:500']], ['isi.*' => 'Tulis pesan paling banyak 500 huruf.']);

        $obrolan->pesan()->create(['user_id' => $saya->id, 'isi' => trim($data['isi'])]);
        $obrolan->touch();

        // Satu kabar yang belum dibaca per obrolan, supaya daftar notifikasi tidak penuh.
        $penerima = $obrolan->pengguna_id === $saya->id ? $obrolan->lawan_id : $obrolan->pengguna_id;
        $tujuan = "/chat/{$obrolan->id}";
        Pemberitahuan::where('user_id', $penerima)->where('tujuan', $tujuan)->whereNull('dibaca_pada')->delete();
        Pemberitahuan::untuk($penerima, 'Pesan dari '.Obrolan::nama($saya), trim($data['isi']), 'chat', $tujuan);

        return $this->isi($saya, $obrolan);
    }

    private function peserta(User $user, Obrolan $obrolan): void
    {
        // 404, supaya orang lain tidak tahu obrolan itu ada.
        abort_unless(in_array($user->id, [$obrolan->pengguna_id, $obrolan->lawan_id], true), 404);
    }

    private function isi(User $saya, Obrolan $obrolan): JsonResponse
    {
        $lawan = $obrolan->pengguna_id === $saya->id ? $obrolan->lawan : $obrolan->pengguna;

        return response()->json([
            'id' => $obrolan->id,
            'nama' => Obrolan::nama($lawan),
            'keterangan' => $this->keterangan($lawan),
            'pesan' => $obrolan->pesan()->latest('id')->limit(100)->get()->reverse()->values()->map(fn (PesanObrolan $p) => [
                'id' => $p->id,
                'isi' => $p->disembunyikan_pada ? 'Pesan disembunyikan admin' : $p->isi,
                'saya' => $p->user_id === $saya->id,
                'disembunyikan' => $p->disembunyikan_pada !== null,
            ]),
        ]);
    }

    private function keterangan(User $lawan): string
    {
        if (! $lawan->peran->penjual()) {
            return $lawan->peran === Peran::Admin ? 'Bantuan dan laporan' : 'Pembeli';
        }
        $peran = ucfirst($lawan->peran->value);
        $menit = self::lamaBalas($lawan);

        return $menit === null ? trim("{$peran}, ".$lawan->penjual?->lokasi, ', ') : "{$peran}, dibalas sekitar {$menit} menit";
    }

    /** Nilai tengah lama penjual membalas, dari pesan sungguhan. Kosong jika contohnya kurang dari tiga. */
    private static function lamaBalas(User $penjual): ?int
    {
        $lama = [];
        foreach (Obrolan::where('lawan_id', $penjual->id)->latest('updated_at')->limit(20)->get() as $o) {
            $menunggu = null;
            foreach ($o->pesan()->latest('id')->limit(40)->get()->reverse() as $p) {
                if ($p->user_id !== $penjual->id) {
                    $menunggu ??= $p->created_at;
                } elseif ($menunggu) {
                    $lama[] = $menunggu->diffInMinutes($p->created_at);
                    $menunggu = null;
                }
            }
        }
        if (count($lama) < 3) {
            return null;
        }
        sort($lama);

        return max(1, (int) round($lama[intdiv(count($lama), 2)]));
    }
}

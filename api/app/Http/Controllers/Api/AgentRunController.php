<?php

namespace App\Http\Controllers\Api;

use App\Enums\JenisRun;
use App\Enums\StatusApproval;
use App\Enums\StatusKasus;
use App\Enums\StatusRun;
use App\Http\Controllers\Controller;
use App\Http\Resources\AgentRunResource;
use App\Jobs\JalankanAgen;
use App\Models\AgentRun;
use App\Models\Approval;
use App\Models\AuditLog;
use App\Models\Kasus;
use App\Models\Produk;
use App\Models\User;
use App\Support\Foto;
use App\Support\JawabanPenawaran;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class AgentRunController extends Controller
{
    /** Dua pengguna yang memulai bersamaan bisa saling mengunci di MySQL, jadi transaksinya diulang. */
    private const ULANG = 5;

    /** Memulai run baru. Dengan "lanjutkan", draf lama ditolak dan percakapannya diteruskan. */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'masukan' => ['required', 'string', 'min:3', 'max:500'],
            'lanjutkan' => ['nullable', 'uuid'],
        ]);
        $user = $request->user();

        $run = DB::transaction(function () use ($user, $data) {
            $this->jagaBatas($user);
            $lama = isset($data['lanjutkan']) ? $this->tutupDraf($user, $data['lanjutkan']) : null;

            return $user->agentRuns()->create([
                'jenis' => JenisRun::Belanja,
                'masukan' => $data['masukan'],
                'status' => StatusRun::Berjalan,
                'conversation_id' => $lama?->conversation_id,
                'model' => $lama?->model,
            ]);
        }, self::ULANG);
        JalankanAgen::dispatch($run);

        return $this->tampil($run)->response()->setStatusCode(201);
    }

    /** Penjual meminta agen menilai semua penawaran untuk satu produknya. */
    public function nilai(Request $request): JsonResponse
    {
        $produk = Produk::findOrFail($request->validate(['produk_id' => ['required', 'integer']])['produk_id']);
        Gate::authorize('update', $produk);
        $user = $request->user();

        $run = DB::transaction(function () use ($user, $produk) {
            $this->jagaBatas($user);
            abort_if(JawabanPenawaran::menunggu($produk)->isEmpty(), 409, 'Tidak ada penawaran yang menunggu jawaban.');
            $user->agentRuns()->where('produk_id', $produk->id)->where('status', StatusRun::MenungguPersetujuan)->pluck('id')
                ->each(fn (string $id) => $this->tutupDraf($user, $id));

            return $user->agentRuns()->create([
                'jenis' => JenisRun::Penawaran,
                'produk_id' => $produk->id,
                'masukan' => 'Nilai semua penawaran yang menunggu untuk produk ini.',
                'status' => StatusRun::Berjalan,
            ]);
        }, self::ULANG);
        JalankanAgen::dispatch($run);

        return $this->tampil($run)->response()->setStatusCode(201);
    }

    /** Penjual mengirim foto dan cerita. Dengan "lanjutkan", draf lama ditolak dan fotonya dipakai lagi. */
    public function listing(Request $request): JsonResponse
    {
        Gate::authorize('create', Produk::class);
        $data = $request->validate([
            'foto' => ['required_without:lanjutkan', 'prohibits:lanjutkan', ...Foto::ATURAN],
            // Perekam di HP berhenti di 60 detik, sekitar 0,5 MB. HP sering menulis m4a sebagai video/mp4 tanpa gambar.
            'suara' => ['nullable', 'file', 'mimetypes:audio/mp4,audio/x-m4a,audio/m4a,video/mp4', 'max:1024', 'prohibits:lanjutkan'],
            'teks' => ['required_without:suara', 'prohibits:suara', 'string', 'min:3', 'max:500'],
            'lanjutkan' => ['nullable', 'uuid'],
        ], [
            'foto.required_without' => 'Ambil foto barangnya dulu.',
            'foto.dimensions' => 'Foto terlalu besar. Paling besar 4000 x 4000 piksel.',
            'teks.required_without' => 'Rekam suara atau tulis ceritanya dulu.',
            'suara.mimetypes' => 'Rekaman suara tidak dikenali. Rekam ulang atau ketik saja.',
            'suara.max' => 'Rekaman terlalu panjang. Paling lama 60 detik.',
        ]);
        $user = $request->user();
        $foto = isset($data['foto']) ? Foto::bersihkan($data['foto']) : null;
        $map = 'listing/'.Str::uuid();

        $run = DB::transaction(function () use ($user, $data, $foto, $map) {
            $this->jagaBatas($user);
            $lama = isset($data['lanjutkan']) ? $this->tutupDraf($user, $data['lanjutkan']) : null;
            abort_if($lama && ! $lama->foto, 409, 'Listing ini tidak bisa dilanjutkan. Mulai dari foto baru.');

            if ($foto) {
                Storage::disk('local')->put("{$map}.jpg", $foto);
            }

            return $user->agentRuns()->create([
                'jenis' => JenisRun::Listing,
                'masukan' => $data['teks'] ?? '',
                'status' => StatusRun::Berjalan,
                'foto' => $lama?->foto ?? "{$map}.jpg",
                'suara' => isset($data['suara']) ? Storage::disk('local')->putFileAs('listing', $data['suara'], basename($map).'.m4a') : null,
                'conversation_id' => $lama?->conversation_id,
                'model' => $lama?->model,
            ]);
        }, self::ULANG);
        JalankanAgen::dispatch($run);

        return $this->tampil($run)->response()->setStatusCode(201);
    }

    /** Admin meminta agen mengumpulkan bukti satu kasus. Usulan lama diganti. */
    public function kasus(Request $request, Kasus $kasus): JsonResponse
    {
        $user = $request->user();

        $run = DB::transaction(function () use ($user, $kasus) {
            $this->jagaBatas($user);
            $kasus = Kasus::lockForUpdate()->findOrFail($kasus->id);
            abort_unless($kasus->status === StatusKasus::Baru, 409, 'Kasus ini sudah diberi arahan.');
            // Dua layar yang terbuka bersamaan memakai pemeriksaan yang sama.
            if ($kasus->runs()->where('status', StatusRun::Berjalan)->exists()) {
                return null;
            }
            $kasus->tutupUsulan($user);

            return $user->agentRuns()->create([
                'jenis' => JenisRun::Kasus,
                'kasus_id' => $kasus->id,
                'produk_id' => $kasus->produk_id,
                'masukan' => 'Periksa kasus ini.',
                'status' => StatusRun::Berjalan,
            ]);
        }, self::ULANG);
        if ($run) {
            JalankanAgen::dispatch($run);
        }

        return KasusController::lengkap($kasus)->response()->setStatusCode(201);
    }

    public function show(AgentRun $run): AgentRunResource
    {
        Gate::authorize('view', $run);
        AgentRun::tutupYangMacet($run->user_id);

        return $this->tampil($run);
    }

    public function jawab(Request $request, AgentRun $run): AgentRunResource
    {
        Gate::authorize('update', $run);
        $jawaban = $request->validate(['jawaban' => ['required', 'string', 'max:500']])['jawaban'];

        DB::transaction(function () use ($request, $run, $jawaban) {
            $this->jagaBatas($request->user(), harian: false);
            $run = AgentRun::lockForUpdate()->findOrFail($run->id);
            abort_unless($run->status === StatusRun::ButuhJawaban, 409, 'Agen tidak sedang menunggu jawaban.');

            $daftar = collect($run->pertanyaan['daftar']);
            $run->update([
                'status' => StatusRun::Berjalan,
                'pertanyaan' => null,
                'riwayat' => [...$run->riwayat ?? [], [
                    'teks' => $daftar->pluck('teks')->implode("\n"),
                    'topik' => $daftar->pluck('topik')->all(),
                    'jawaban' => $jawaban,
                    'lewat_tool' => $run->pertanyaan['lewat_tool'],
                    // Letak percakapan ini di antara langkah agen.
                    'setelah' => (int) $run->langkah()->max('id'),
                ]],
            ]);
        }, self::ULANG);
        JalankanAgen::dispatch($run->refresh());

        return $this->tampil($run);
    }

    private function tampil(AgentRun $run): AgentRunResource
    {
        return new AgentRunResource($run->refresh()->load(AgentRunResource::RELASI));
    }

    private function jagaBatas(User $user, bool $harian = true): void
    {
        // Mengunci pengguna supaya dua permintaan bersamaan tidak lolos bersama.
        $user = User::lockForUpdate()->findOrFail($user->id);
        AgentRun::tutupYangMacet($user->id);

        $aktif = $user->agentRuns()->where('status', StatusRun::Berjalan)->count();
        // Akun demo dipakai banyak orang sekaligus, jadi batasnya lebih longgar.
        $batas = config($user->is_demo ? 'ai.batas.demo' : 'ai.batas');
        abort_if($aktif >= $batas['run_aktif'], 429, 'Agen masih mengerjakan permintaanmu sebelumnya. Tunggu sampai selesai.');

        if ($harian) {
            $maks = $batas['run_harian'];
            $hariIni = $user->agentRuns()->where('created_at', '>=', today())->count();
            abort_if($hariIni >= $maks, 429, "Batas {$maks} permintaan agen hari ini sudah habis. Coba lagi besok, atau lanjutkan tanpa agen.");
        }
    }

    private function tutupDraf(User $user, string $id): AgentRun
    {
        $lama = AgentRun::findOrFail($id);
        Gate::authorize('update', $lama);

        $draf = Approval::where('agent_run_id', $lama->id)->lockForUpdate()->get();
        abort_if($draf->contains('status', StatusApproval::Disetujui), 409, 'Draf ini sudah disetujui.');
        foreach ($draf->where('status', StatusApproval::Menunggu) as $d) {
            $d->update(['status' => StatusApproval::Ditolak, 'pemutus_id' => $user->id, 'diputus_pada' => now()]);
            AuditLog::catat($user, 'approval.ditolak', 'Draf diubah pengguna', $d);
        }
        if ($lama->status === StatusRun::MenungguPersetujuan) {
            $lama->update(['status' => StatusRun::Ditolak]);
        }

        return $lama;
    }
}

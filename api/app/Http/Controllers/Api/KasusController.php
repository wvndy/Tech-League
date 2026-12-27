<?php

namespace App\Http\Controllers\Api;

use App\Enums\JenisKasus;
use App\Enums\StatusKasus;
use App\Enums\StatusPesanan;
use App\Enums\StatusRun;
use App\Enums\Tindakan;
use App\Exceptions\RencanaDitolak;
use App\Http\Controllers\Controller;
use App\Http\Resources\KasusResource;
use App\Models\AgentRun;
use App\Models\AuditLog;
use App\Models\Kasus;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Support\PelaksanaTindakan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

/** Kasus untuk admin: daftar, bukti, arahan, dan putusan sengketa. */
class KasusController extends Controller
{
    public function index(): JsonResponse
    {
        $baru = Kasus::where('status', StatusKasus::Baru)->with(KasusResource::RELASI)
            ->orderByRaw("tingkat = 'tinggi' desc")->latest('id')->get();
        $diarahkan = Kasus::whereNotNull('arahan')->with(KasusResource::RELASI)
            ->where(fn ($q) => $q->where('status', StatusKasus::Diproses)->orWhere('updated_at', '>=', today()))
            ->latest('updated_at')->limit(20)->get();
        $periksa = AuditLog::where('aksi', 'kasus.pemeriksaan')->latest('id')->first();

        return response()->json([
            'baru' => KasusResource::collection($baru),
            'diarahkan' => KasusResource::collection($diarahkan->where('status', '!=', StatusKasus::Baru)->values()),
            'pemeriksaan' => $periksa ? [...$periksa->data, 'jam' => $periksa->created_at->isToday() ? $periksa->created_at->format('H.i') : $periksa->created_at->translatedFormat('j M, H.i')] : null,
            'tindakan' => TindakanController::menunggu()->sum(fn ($a) => count($a->payload['item'])),
            'platform' => $this->platform(),
        ]);
    }

    public function show(Kasus $kasus): KasusResource
    {
        $kasus->runs()->where('status', StatusRun::Berjalan)->pluck('user_id')->each(fn (int $id) => AgentRun::tutupYangMacet($id));

        return self::lengkap($kasus);
    }

    /** "pantau" menutup usulan agen. "tindak" membawa usulannya ke daftar tindakan, belum menjalankannya. */
    public function arahan(Request $request, Kasus $kasus): KasusResource
    {
        $arahan = $request->validate(['arahan' => ['required', 'in:pantau,tindak']])['arahan'];

        DB::transaction(function () use ($request, $kasus, $arahan) {
            $kasus = $this->kunci($kasus);
            abort_if($kasus->jenis === JenisKasus::Sengketa, 422, 'Sengketa diputuskan dengan mengembalikan atau meneruskan dana.');
            abort_if($this->agenBerjalan($kasus), 409, 'Agen masih memeriksa kasus ini. Tunggu sampai selesai.');
            if ($arahan === 'pantau') {
                $kasus->tutupUsulan($request->user());
            } else {
                abort_unless($kasus->runs()->where('status', StatusRun::MenungguPersetujuan)->exists(), 409, 'Belum ada usulan tindakan dari agen.');
            }
            $kasus->update(['status' => StatusKasus::Diproses, 'arahan' => $arahan]);
            AuditLog::catat($request->user(), "kasus.{$arahan}", ($arahan === 'pantau' ? 'Dipantau: ' : 'Ditindaklanjuti: ').$kasus->judul, $kasus);
        });

        return self::lengkap($kasus);
    }

    /** Putusan sengketa. Memindahkan dana, jadi admin harus mengonfirmasi dan totalnya harus sama dengan yang dilihat. */
    public function putus(Request $request, Kasus $kasus): KasusResource
    {
        $data = $request->validate([
            'putusan' => ['required', 'in:refund,terus'],
            'total' => ['required', 'integer'],
            'konfirmasi' => ['accepted'],
        ]);
        $tindakan = $data['putusan'] === 'refund' ? Tindakan::KembalikanDana : Tindakan::TeruskanDana;

        DB::transaction(function () use ($request, $kasus, $data, $tindakan) {
            $admin = $request->user();
            $kasus = $this->kunci($kasus);
            abort_unless($kasus->jenis === JenisKasus::Sengketa, 422, 'Kasus ini bukan sengketa.');
            abort_if($this->agenBerjalan($kasus), 409, 'Agen masih memeriksa kasus ini. Tunggu sampai selesai.');
            abort_unless($kasus->pesanan?->total === $data['total'], 409, 'Jumlah dananya berbeda. Muat ulang kasus ini.');
            try {
                PelaksanaTindakan::jalankan($kasus, $tindakan, $admin);
            } catch (RencanaDitolak $e) {
                abort(409, $e->getMessage());
            }
            $kasus->tutupUsulan($admin, setuju: $tindakan);
            $kasus->update(['status' => StatusKasus::Selesai, 'arahan' => $data['putusan']]);
        });

        return self::lengkap($kasus);
    }

    /** Dibuka lewat alamat bertanda tangan yang hanya diberikan ke admin. */
    public function foto(Kasus $kasus): StreamedResponse
    {
        abort_unless($kasus->foto && Storage::disk('local')->exists($kasus->foto), 404);

        return Storage::disk('local')->response($kasus->foto, headers: ['Cache-Control' => 'private, max-age=3600']);
    }

    public static function lengkap(Kasus $kasus): KasusResource
    {
        $hasil = new KasusResource($kasus->refresh()->load([...KasusResource::RELASI, 'pesanan']));
        $hasil->lengkap = true;

        return $hasil;
    }

    private function kunci(Kasus $kasus): Kasus
    {
        $kasus = Kasus::lockForUpdate()->findOrFail($kasus->id);
        abort_unless($kasus->status === StatusKasus::Baru, 409, 'Kasus ini sudah diberi arahan.');

        return $kasus;
    }

    private function agenBerjalan(Kasus $kasus): bool
    {
        return $kasus->runs()->where('status', StatusRun::Berjalan)->exists();
    }

    private function platform(): array
    {
        $produk = Produk::tersedia()->with('acuan')->get()->filter(fn (Produk $p) => $p->hargaAcuan() !== null);
        $dibayar = Pesanan::whereNotNull('dibayar_pada')->count();
        $sengketa = Kasus::where('jenis', JenisKasus::Sengketa)->count();

        return [
            'di_bawah_acuan' => $produk->isEmpty() ? 0 : (int) round($produk->filter(fn (Produk $p) => $p->harga < $p->hargaAcuan())->count() / $produk->count() * 100),
            'dana_ditahan' => (int) Pesanan::whereIn('status', StatusPesanan::ditahan())->sum('total'),
            'bersengketa' => $dibayar ? (int) round($sengketa / $dibayar * 100) : 0,
            'penjual_aktif' => Produk::tersedia()->distinct()->count('penjual_id'),
        ];
    }
}

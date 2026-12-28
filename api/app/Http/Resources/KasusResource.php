<?php

namespace App\Http\Resources;

use App\Ai\Tools\UsulkanTindakan;
use App\Enums\JenisKasus;
use App\Enums\StatusApproval;
use App\Enums\StatusKasus;
use App\Enums\StatusRun;
use App\Enums\Tindakan;
use App\Models\Approval;
use App\Models\Kasus;
use App\Support\BuktiKasus;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\URL;

/** @mixin Kasus */
class KasusResource extends JsonResource
{
    /** Relasi yang harus dimuat lebih dulu. */
    public const RELASI = ['produk.acuan', 'produk.penjual.user', 'produk.penilaian'];

    /** Isi lengkap untuk layar 56: bukti, kerja agen, dan usulannya. */
    public bool $lengkap = false;

    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'jenis' => $this->jenis->value,
            'judul' => $this->judul,
            'ringkasan' => $this->ringkasan,
            'tingkat' => $this->tingkat,
            'terbuka' => $this->status === StatusKasus::Baru,
            'arahan' => $this->labelArahan(),
            'is_contoh' => $this->is_contoh,
            'produk' => $this->jenis === JenisKasus::Harga && $this->produk ? new ProdukResource($this->produk) : null,
            $this->mergeWhen($this->lengkap, fn () => $this->rincian()),
        ];
    }

    private function rincian(): array
    {
        $run = $this->runs()->with(AgentRunResource::RELASI)->latest()->latest('id')->first();
        $draf = $run?->approvals->where('aksi', UsulkanTindakan::AKSI)->sortByDesc('created_at')->first();

        return [
            'bukti' => BuktiKasus::untuk($this->resource),
            // Alamat foto tetap sama selama satu jam, supaya tidak diunduh ulang setiap kali layar disegarkan.
            'foto' => $this->foto ? URL::temporarySignedRoute('kasus.foto', now()->startOfHour()->addHours(2), ['kasus' => $this->id]) : null,
            'dana' => $this->pesanan?->total,
            'run' => $run ? new AgentRunResource($run) : null,
            'ketidakpastian' => $draf?->payload['ketidakpastian'],
            'usulan' => $draf ? self::tindakan($draf) : [],
            'bisa_ditindak' => $this->status === StatusKasus::Baru && $run?->status === StatusRun::MenungguPersetujuan && $draf?->status === StatusApproval::Menunggu,
        ];
    }

    /** Judul dan tingkat risiko selalu dari server, hanya alasannya yang dari agen. */
    public static function tindakan(Approval $draf): array
    {
        return array_map(function (array $i) use ($draf) {
            $t = Tindakan::from($i['kode']);

            return ['id' => "{$draf->id}:{$i['kode']}", 'judul' => $t->judul(), 'keterangan' => $t->keterangan(), 'alasan' => $i['alasan'], 'berisiko' => $t->berisiko()];
        }, $draf->payload['item']);
    }

    private function labelArahan(): ?string
    {
        return match ($this->arahan) {
            'refund' => 'Dana dikembalikan ke pembeli',
            'terus' => 'Dana diteruskan ke penjual',
            'pantau' => $this->status === StatusKasus::Selesai ? 'Selesai tanpa tindakan' : 'Dipantau, dicek lagi besok',
            'tindak' => $this->status === StatusKasus::Selesai ? 'Ditindak' : 'Menunggu persetujuan tindakan',
            default => null,
        };
    }
}

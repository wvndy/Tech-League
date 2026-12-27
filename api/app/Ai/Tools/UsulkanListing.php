<?php

namespace App\Ai\Tools;

use App\Enums\StatusApproval;
use App\Enums\StatusLangkah;
use App\Exceptions\RencanaDitolak;
use App\Models\AgentRun;
use App\Models\AgentStep;
use App\Models\AuditLog;
use App\Support\RencanaListing;
use App\Support\RencanaPesanan;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Laravel\Ai\Tools\Request;

/** Membuat draf listing yang menunggu persetujuan. Tool ini tidak pernah menyimpan produk. */
class UsulkanListing extends ToolJala
{
    public const AKSI = 'terbitkan_listing';

    public function description(): string
    {
        return 'Serahkan draf listing untuk diperiksa penjual. Panggil setelah jumlah, satuan, penyimpanan, dan waktu panen jelas.';
    }

    public function schema(JsonSchema $schema): array
    {
        return [
            'komoditas' => $schema->string()->description('Nama persis dari cari_komoditas.')->required(),
            'jumlah' => $schema->number()->description('Angka yang disebut penjual, dalam satuan di bawah.')->required(),
            'satuan' => $schema->string()->enum(array_keys(RencanaListing::SATUAN))->required(),
            'penyimpanan' => $schema->string()->enum($this->penyimpanan())->required(),
            'tanggal_panen' => $schema->string()->description('Tanggal panen atau tangkap, YYYY-MM-DD.')->required(),
            'waktu_panen' => $schema->string()->enum(array_keys(RencanaListing::WAKTU))->required(),
            'asal' => $schema->string()->description('Nama tempat yang disebut penjual. Kosongkan jika tidak disebut.')->required(),
        ];
    }

    public function handle(Request $request): string
    {
        $isi = $request->validate([
            'komoditas' => ['required', 'string', 'max:60'],
            'jumlah' => ['required', 'numeric', 'gt:0'],
            'satuan' => ['required', Rule::in(array_keys(RencanaListing::SATUAN))],
            'penyimpanan' => ['required', Rule::in($this->penyimpanan())],
            'tanggal_panen' => ['required', 'date_format:Y-m-d'],
            'waktu_panen' => ['required', Rule::in(array_keys(RencanaListing::WAKTU))],
            'asal' => ['nullable', 'string'],
        ]);

        if ($this->run->punyaDraf()) {
            return $this->tolak('Draf sudah dibuat di run ini.');
        }
        $terbaca = AgentStep::whereIn('agent_run_id', $this->percakapan()->pluck('id'))->where('tool', 'baca_foto')->where('status', StatusLangkah::Selesai)->exists();
        if (! $terbaca) {
            return $this->tolak('Foto belum menunjukkan barang yang dijual.', 'Panggil baca_foto. Jika sudah, minta penjual mengambil ulang fotonya.');
        }

        $ucapan = $this->ucapan();
        $satuan = array_keys(array_filter(RencanaListing::SATUAN, fn ($s) => preg_match($s['pola'], $ucapan)));
        if (! $this->cocok($isi['satuan'], $satuan, 'satuan')) {
            return $this->tolak('Satuannya belum jelas dari penjual.', 'Panggil tanya_pengguna dengan topik satuan, lalu usulkan lagi.');
        }
        $penyimpanan = array_filter($this->penyimpanan(), fn ($p) => mb_stripos($ucapan, $p) !== false);
        if (! $this->cocok($isi['penyimpanan'], $penyimpanan, 'penyimpanan')) {
            return $this->tolak('Cara penyimpanannya belum jelas dari penjual.', 'Panggil tanya_pengguna dengan topik penyimpanan, lalu usulkan lagi.');
        }
        // Nama tempat hanya dipakai jika benar-benar disebut penjual.
        $asal = $this->teks($isi['asal'] ?? '', 40);
        $isi['asal'] = $asal !== '' && mb_stripos($ucapan, $asal) !== false ? $asal : null;

        try {
            $rencana = RencanaListing::susun($isi);
        } catch (RencanaDitolak $e) {
            return $this->tolak($e->getMessage(), 'Jelaskan ke penjual, atau tanya jika ada yang salah tercatat.');
        }

        DB::transaction(function () use ($rencana) {
            $draf = $this->run->approvals()->create([
                'user_id' => $this->run->user_id,
                'aksi' => self::AKSI,
                'payload' => $rencana,
                'status' => StatusApproval::Menunggu,
            ]);
            AuditLog::catat(null, 'agen.usulkan_listing', "Agen menyusun draf listing {$rencana['komoditas']}", $draf, ['run' => $this->run->id]);
        });
        $this->ringkasan = "{$rencana['komoditas']} ".RencanaPesanan::angka($rencana['stok']).' kg, menunggu persetujuanmu';

        return $this->hasil(['pesan' => 'Draf dibuat dan menunggu persetujuan penjual.']);
    }

    /** Pilihan model harus sama dengan yang disebut penjual. Jika tidak ada yang persis sama, penjual harus sudah ditanya. */
    private function cocok(string $pilihan, array $disebut, string $topik): bool
    {
        return $disebut ? in_array($pilihan, $disebut, true) : $this->sudahDitanya($topik);
    }

    /** Semua yang dikatakan penjual di percakapan ini. */
    private function ucapan(): string
    {
        return $this->percakapan()->flatMap(fn (AgentRun $r) => [$r->masukan, ...array_column($r->riwayat ?? [], 'jawaban')])->implode("\n");
    }

    /** @return list<string> */
    private function penyimpanan(): array
    {
        return array_values(array_unique(array_merge(...array_map(array_keys(...), array_values(RencanaListing::PENYIMPANAN)))));
    }
}

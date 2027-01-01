<?php

namespace App\Ai\Tools;

use App\Enums\StatusApproval;
use App\Exceptions\RencanaDitolak;
use App\Models\AuditLog;
use App\Support\JawabanPenawaran;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Laravel\Ai\Tools\Request;

/** Membuat rekomendasi yang menunggu persetujuan. Tool ini tidak pernah mengirim jawaban. */
class UsulkanJawaban extends ToolJala
{
    public const AKSI = 'jawab_penawaran';

    public function description(): string
    {
        return 'Serahkan rekomendasi jawaban untuk diperiksa penjual. Panggil sekali, untuk semua penawaran yang menunggu.';
    }

    public function schema(JsonSchema $schema): array
    {
        return ['jawaban' => $schema->array()->items($schema->object([
            'penawaran_id' => $schema->integer()->required(),
            'keputusan' => $schema->string()->enum(JawabanPenawaran::KEPUTUSAN)->required(),
            'harga_balik' => $schema->integer()->description('Hanya untuk balik, rupiah per satuan. Isi 0 untuk terima dan tolak.')->required(),
            'alasan' => $schema->string()->description('Satu kalimat pendek.')->required(),
        ]))->required()];
    }

    public function handle(Request $request): string
    {
        $jawaban = $request->validate([
            'jawaban' => ['required', 'array', 'min:1', 'max:'.JawabanPenawaran::MAKS],
            'jawaban.*.penawaran_id' => ['required', 'integer', 'distinct'],
            'jawaban.*.keputusan' => ['required', Rule::in(JawabanPenawaran::KEPUTUSAN)],
            'jawaban.*.harga_balik' => ['nullable', 'integer', 'min:0'],
            'jawaban.*.alasan' => ['required', 'string'],
        ])['jawaban'];

        if ($this->run->punyaDraf()) {
            return $this->tolak('Rekomendasi sudah dibuat di run ini.');
        }

        $produk = $this->run->produk()->firstOrFail();
        $menunggu = JawabanPenawaran::menunggu($produk);
        if ($menunggu->pluck('id')->diff(array_column($jawaban, 'penawaran_id'))->isNotEmpty()) {
            return $this->tolak('Belum semua penawaran dijawab.', 'Isi jawaban untuk setiap penawaran_id dari baca_penawaran.');
        }
        if ($menunggu->sum('jumlah') > JawabanPenawaran::stokBebas($produk) && ! $this->sudahDitanya('prioritas')) {
            return $this->tolak('Stok tidak cukup dan penjual belum ditanya siapa yang didahulukan.', 'Panggil tanya_pengguna dengan topik prioritas, lalu usulkan lagi.');
        }

        $prioritas = $this->prioritas();
        $kebagian = $prioritas ? JawabanPenawaran::kebagianStok($produk)[$prioritas] : [];
        $saran = $prioritas ? 'Terima atau tawar balik hanya penawaran_id '.implode(', ', $kebagian).'. Tolak yang lain.' : 'Perbaiki susunannya.';

        try {
            $rencana = JawabanPenawaran::susun($produk, array_map(fn ($j) => [...$j, 'alasan' => $this->teks($j['alasan'], 120)], $jawaban));
        } catch (RencanaDitolak $e) {
            return $this->tolak($e->getMessage(), $saran);
        }
        $dipilih = collect($rencana['item'])->where('keputusan', '!=', 'tolak')->pluck('penawaran_id');
        if ($prioritas && $dipilih->sort()->values()->all() !== collect($kebagian)->sort()->values()->all()) {
            return $this->tolak('Susunannya belum sesuai prioritas '.mb_strtolower($prioritas).'.', $saran);
        }

        DB::transaction(function () use ($rencana) {
            $draf = $this->run->approvals()->create([
                'user_id' => $this->run->user_id,
                'aksi' => self::AKSI,
                'payload' => $rencana,
                'status' => StatusApproval::Menunggu,
            ]);
            AuditLog::catat(null, 'agen.usulkan_jawaban', 'Agen menyusun rekomendasi jawaban penawaran', $draf, ['run' => $this->run->id, 'hasil' => $rencana['hasil']]);
        });
        $this->ringkasan = count($rencana['item']).' jawaban, menunggu persetujuanmu';

        return $this->hasil(['pesan' => 'Rekomendasi dibuat dan menunggu persetujuan penjual.']);
    }

    /** Prioritas yang dipilih penjual di run ini. Kosong kalau penjual menulis jawaban sendiri. */
    private function prioritas(): ?string
    {
        $jawaban = collect($this->run->riwayat)->filter(fn (array $r) => in_array('prioritas', $r['topik'] ?? [], true))->last()['jawaban'] ?? '';

        return collect(array_keys(JawabanPenawaran::PRIORITAS))->first(fn (string $p) => mb_strtolower($p) === mb_strtolower(trim($jawaban)));
    }
}

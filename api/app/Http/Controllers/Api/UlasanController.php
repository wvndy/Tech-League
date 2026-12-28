<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPesanan;
use App\Http\Controllers\Controller;
use App\Http\Resources\PesananResource;
use App\Models\AuditLog;
use App\Models\Pemberitahuan;
use App\Models\Pesanan;
use App\Models\Ulasan;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

/** Ulasan hanya dari pembeli yang sudah menerima barangnya, satu kali per barang. */
class UlasanController extends Controller
{
    public const LABEL = ['Segar', 'Harga sesuai', 'Cepat sampai', 'Kemasan rapi'];

    public function store(Request $request, Pesanan $pesanan): PesananResource
    {
        Gate::authorize('update', $pesanan);
        $data = $request->validate([
            'item_id' => ['required', 'integer'],
            'bintang' => ['required', 'integer', 'between:1,5'],
            'label' => ['nullable', 'array', 'max:4'],
            'label.*' => [Rule::in(self::LABEL)],
            'isi' => ['nullable', 'string', 'max:500'],
        ], ['bintang.*' => 'Pilih 1 sampai 5 bintang.']);
        abort_unless($pesanan->status === StatusPesanan::Selesai, 409, 'Ulasan bisa ditulis setelah barang kamu terima.');
        $item = $pesanan->item()->with('penjual')->findOrFail($data['item_id']);

        try {
            $ulasan = Ulasan::create([
                'user_id' => $request->user()->id,
                'pesanan_item_id' => $item->id,
                'produk_id' => $item->produk_id,
                'bintang' => $data['bintang'],
                'label' => ($data['label'] ?? []) ? implode(', ', array_unique($data['label'])) : null,
                'isi' => trim($data['isi'] ?? '') ?: null,
            ]);
        } catch (UniqueConstraintViolationException) {
            abort(409, 'Barang ini sudah kamu ulas.');
        }

        AuditLog::catat($request->user(), 'ulasan.dibuat', "Ulasan {$ulasan->bintang} bintang untuk {$item->nama}", $ulasan);
        Pemberitahuan::untuk($item->penjual->user_id, "Ulasan baru, {$ulasan->bintang} bintang", "{$request->user()->name} mengulas {$item->nama}.", 'star', '/toko/produk');

        return new PesananResource($pesanan->load(PesananResource::RELASI));
    }
}

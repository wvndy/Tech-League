<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Alamat;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

class AlamatController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        return $this->daftar($request->user());
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nama' => ['required', 'string', 'min:2', 'max:100'],
            'alamat' => ['required', 'string', 'min:10', 'max:255'],
        ]);
        $user = $request->user();

        // Alamat pertama langsung menjadi alamat utama.
        $user->alamat()->create([...$data, 'utama' => ! $user->alamat()->exists()]);

        return $this->daftar($user)->setStatusCode(201);
    }

    public function jadikanUtama(Request $request, Alamat $alamat): JsonResponse
    {
        Gate::authorize('update', $alamat);

        DB::transaction(function () use ($request, $alamat) {
            $request->user()->alamat()->update(['utama' => false]);
            $alamat->update(['utama' => true]);
        });

        return $this->daftar($request->user());
    }

    private function daftar(User $user): JsonResponse
    {
        return response()->json(['alamat' => $user->alamat()->orderBy('id')->get(['id', 'nama', 'alamat', 'patokan', 'utama'])]);
    }
}

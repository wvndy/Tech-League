<?php

namespace App\Ai\Tools;

use App\Ai\JagaBatas;
use Closure;
use Illuminate\Contracts\JsonSchema\JsonSchema;
use Laravel\Ai\Files\File;
use Laravel\Ai\StructuredAnonymousAgent;
use Throwable;

/** Tool yang membaca berkas unggahan dengan model. Model pembaca ini tidak punya tool, jadi hanya bisa mengembalikan data. */
abstract class ToolPembaca extends ToolJala
{
    private const DETIK = 20;

    public function schema(JsonSchema $schema): array
    {
        return [];
    }

    /** @param  Closure(JsonSchema): array  $skema */
    protected function baca(string $model, string $perintah, File $berkas, Closure $skema): array
    {
        $panggil = function (string $model) use ($perintah, $berkas, $skema): array {
            JagaBatas::pakaiKuota($model);

            return (new StructuredAnonymousAgent($perintah, [], [], $skema))
                ->prompt('Baca berkas ini.', [$berkas], 'gemini', $model, self::DETIK)->toArray();
        };

        try {
            return $panggil($model);
        } catch (Throwable $e) {
            $cadangan = config('ai.model.cadangan');
            if (! JagaBatas::bolehPindah($e) || blank($cadangan) || $cadangan === $model) {
                throw $e;
            }

            return $panggil($cadangan);
        }
    }
}

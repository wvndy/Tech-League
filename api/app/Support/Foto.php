<?php

namespace App\Support;

use Illuminate\Http\UploadedFile;
use Illuminate\Validation\ValidationException;

/** Menggambar ulang foto unggahan, sehingga lokasi GPS dan data lain di dalam berkasnya hilang. */
class Foto
{
    private const SISI = 1600;

    public const ATURAN = ['image', 'mimes:jpg,jpeg,png,webp', 'max:5120', 'dimensions:max_width=4000,max_height=4000'];

    /** @return string isi berkas JPEG */
    public static function bersihkan(UploadedFile $berkas): string
    {
        $asal = @imagecreatefromstring($berkas->getContent()) ?: throw ValidationException::withMessages(['foto' => 'Foto tidak bisa dibaca. Ambil ulang fotonya.']);
        // Arah foto dari kamera tersimpan di EXIF, jadi diterapkan sebelum EXIF dibuang.
        $arah = $berkas->getMimeType() === 'image/jpeg' ? (@exif_read_data($berkas->getRealPath())['Orientation'] ?? 1) : 1;
        $asal = match ($arah) {
            3 => imagerotate($asal, 180, 0),
            6 => imagerotate($asal, 270, 0),
            8 => imagerotate($asal, 90, 0),
            default => $asal,
        };

        [$lebar, $tinggi] = [imagesx($asal), imagesy($asal)];
        $skala = min(1, self::SISI / max($lebar, $tinggi));
        [$l, $t] = [max(1, (int) round($lebar * $skala)), max(1, (int) round($tinggi * $skala))];
        $hasil = imagecreatetruecolor($l, $t);
        imagefill($hasil, 0, 0, imagecolorallocate($hasil, 255, 255, 255));
        imagecopyresampled($hasil, $asal, 0, 0, 0, 0, $l, $t, $lebar, $tinggi);

        ob_start();
        imagejpeg($hasil, null, 82);

        return ob_get_clean();
    }
}

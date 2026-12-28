<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Support\Str;

/** Kode 6 angka yang dikirim ke email pendaftar. */
class KodeVerifikasi extends Mailable
{
    public readonly string $sapaan;

    public function __construct(string $nama, public readonly string $kode)
    {
        // Nama diisi pendaftar, sedangkan alamat tujuannya bisa milik orang lain.
        // Hanya huruf yang dibawa, supaya email resmi JALA tidak bisa dititipi tautan.
        $this->sapaan = trim(Str::limit(preg_replace('/[^\p{L}\' -]+/u', ' ', $nama), 30, ''));
    }

    public function envelope(): Envelope
    {
        return new Envelope(subject: 'Kode verifikasi JALA');
    }

    public function content(): Content
    {
        return new Content(view: 'email.kode', text: 'email.kode-teks');
    }
}

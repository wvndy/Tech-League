<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="referrer" content="no-referrer">
    <title>Atur ulang sandi JALA</title>
    <style>
        body { font: 17px/1.4 Inter, system-ui, sans-serif; background: #F5F8FA; color: #0E2A3D; margin: 0; padding: 32px 20px; }
        main { max-width: 400px; margin: auto; }
        label { display: block; margin-top: 16px; font-weight: 600; }
        input, button { box-sizing: border-box; width: 100%; min-height: 48px; font: inherit; border-radius: 14px; margin-top: 6px; padding: 0 14px; border: 1px solid #48606F; }
        button { margin-top: 24px; background: #087E8B; color: #fff; border: 0; font-weight: 600; }
        .salah { color: #B3261E; }
    </style>
</head>
<body>
<main>
    <h1>Atur ulang sandi</h1>
    @if (session('sukses'))
        <p role="status">{{ session('sukses') }}</p>
    @else
        @foreach ($errors->all() as $pesan)
            <p class="salah" role="alert">{{ $pesan }}</p>
        @endforeach
        <form method="post" action="{{ route('sandi.simpan') }}">
            @csrf
            <input type="hidden" name="token" value="{{ $token }}">
            <input type="hidden" name="email" value="{{ $email }}">
            <label for="password">Kata sandi baru</label>
            <input id="password" name="password" type="password" minlength="8" autocomplete="new-password" required>
            <label for="ulang">Ulangi kata sandi</label>
            <input id="ulang" name="password_confirmation" type="password" minlength="8" autocomplete="new-password" required>
            <button>Simpan</button>
        </form>
    @endif
</main>
</body>
</html>

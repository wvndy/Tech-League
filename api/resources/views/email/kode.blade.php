{{-- Gmail hanya patuh pada tabel dan gaya sebaris. Warnanya sama dengan aplikasi. --}}
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="color-scheme" content="light">
    <title>Kode verifikasi JALA</title>
</head>
<body style="margin:0;padding:0;background:#F5F8FA;">
<div style="display:none;max-height:0;overflow:hidden;opacity:0;">Berlaku 10 menit. Jangan berikan kepada siapa pun.</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background:#F5F8FA;">
    <tr>
        <td align="center" style="padding:32px 16px;">
            <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:440px;font-family:Inter,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#0E2A3D;">
                <tr>
                    <td style="padding:0 4px 16px;">
                        <table role="presentation" cellpadding="0" cellspacing="0" border="0">
                            <tr>
                                <td><img src="{{ $message->embed(resource_path('email/jala.png')) }}" width="40" height="40" alt="" style="display:block;border:0;"></td>
                                <td style="padding-left:12px;font-size:20px;line-height:24px;font-weight:700;color:#123B5D;">JALA</td>
                            </tr>
                        </table>
                    </td>
                </tr>
                <tr>
                    <td style="background:#FFFFFF;border-radius:24px;padding:28px 24px;text-align:left;">
                        <h1 style="margin:0 0 8px;font-size:22px;line-height:28px;font-weight:700;">Verifikasi akunmu</h1>
                        <p style="margin:0 0 20px;font-size:15px;line-height:22px;color:#48606F;">Halo {{ $sapaan }}, masukkan kode ini di aplikasi JALA.</p>
                        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">
                            <tr>
                                <td align="center" style="background:#DCEFF0;border-radius:18px;padding:20px 8px 20px 16px;font-size:34px;line-height:40px;font-weight:700;letter-spacing:8px;color:#06636D;">{{ $kode }}</td>
                            </tr>
                        </table>
                        <p style="margin:12px 0 24px;text-align:center;font-size:13px;line-height:18px;color:#48606F;">Berlaku 10 menit.</p>
                        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">
                            <tr>
                                <td style="background:#FCEFD9;border-radius:14px;padding:12px 16px;font-size:13px;line-height:19px;color:#7E4500;">Jangan berikan kode ini kepada siapa pun, termasuk yang mengaku admin JALA.</td>
                            </tr>
                        </table>
                    </td>
                </tr>
                <tr>
                    <td style="padding:16px 8px 0;text-align:center;font-size:12px;line-height:18px;color:#48606F;">Tidak mendaftar di JALA? Abaikan saja email ini.<br>Email otomatis, tidak perlu dibalas.</td>
                </tr>
            </table>
        </td>
    </tr>
</table>
</body>
</html>

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/inti/peran.dart';

import 'alat_uji.dart';

void main() {
  late ServerUji server;
  late PenyimpananUji simpan;

  setUp(() {
    server = ServerUji();
    simpan = PenyimpananUji();
    server.rute['/saya'] = (_) => (200, {'user': akun()['user']});
  });

  Future<void> masuk(WidgetTester t, [String email = 'pembeli@jala.test']) async {
    await t.enterText(find.byType(TextField).at(0), email);
    await t.enterText(find.byType(TextField).at(1), 'contoh1234');
    await ketuk(t, 'Masuk');
  }

  for (final peran in Peran.values) {
    testWidgets('akun ${peran.name} bisa masuk dari splash sampai profil', (t) async {
      server.rute['/masuk'] = (_) => (200, akun(peran.name));
      server.rute['/saya'] = (_) => (200, {'user': akun(peran.name)['user']});
      await bukaAplikasi(t, server, simpan);
      await ketuk(t, 'Mulai');
      await ketuk(t, peran.label);
      await ketuk(t, 'Lanjut sebagai ${peran.label}');
      expect(find.text('Buat akun baru'), peran == Peran.admin ? findsNothing : findsOneWidget);
      expect(find.text('Lupa kata sandi?'), peran == Peran.admin ? findsNothing : findsOneWidget);
      expect(find.text('Nomor HP'), peran == Peran.admin ? findsNothing : findsOneWidget);
      // Tidak ada akun yang terisi sendiri.
      expect(t.widgetList<TextField>(find.byType(TextField)).map((k) => k.controller!.text), everyElement(isEmpty));
      await masuk(t, '${peran.name}@jala.test');
      await ketuk(t, 'Profil');

      expect(find.text('${peran.label}. Akun demo'), findsOneWidget);
      expect(server.masuk.first.$2, {'login': '${peran.name}@jala.test', 'password': 'contoh1234'});
      expect(server.masuk.last.$3, 'Bearer token-${peran.name}');
      expect(simpan.isi, {'token': 'token-${peran.name}', 'peran': peran.name, 'uid': '1'});
    });
  }

  testWidgets('sandi salah menampilkan pesan server dan tidak menyimpan sesi', (t) async {
    server.rute['/masuk'] = (_) => (
      422,
      {
        'message': 'x',
        'errors': {
          'login': ['Email, nomor HP, atau kata sandi salah.'],
        },
      },
    );
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Sudah punya akun');
    await masuk(t);
    expect(find.text('Email, nomor HP, atau kata sandi salah.'), findsOneWidget);
    expect(simpan.isi, isEmpty);
  });

  testWidgets('server mati menampilkan pesan koneksi', (t) async {
    server.mati = true;
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Sudah punya akun');
    await masuk(t);
    expect(find.textContaining('Tidak bisa terhubung ke server'), findsOneWidget);
  });

  testWidgets('daftar memeriksa kolom, lalu kode dari email membuka profil', (t) async {
    server.rute['/daftar'] = (_) => (201, otp);
    server.rute['/otp/verifikasi'] = (isi) => isi['kode'] == '123456'
        ? (200, akun())
        : (
            422,
            {
              'message': 'x',
              'errors': {
                'kode': ['Kode salah atau sudah tidak berlaku.'],
              },
            },
          );
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Sudah punya akun');
    await ketuk(t, 'Buat akun baru');

    await ketuk(t, 'Kirim kode verifikasi');
    expect(find.text('Isi nama lengkap'), findsOneWidget);
    expect(find.text('Nomor minimal 10 angka'), findsOneWidget);
    expect(find.text('Format email belum benar'), findsOneWidget);
    expect(server.masuk, isEmpty);

    for (final (i, isi) in ['Bu Rahma', '081200000009', 'rahma@jala.test', 'rahasia123'].indexed) {
      await t.enterText(find.byType(TextField).at(i), isi);
    }
    await ketuk(t, 'Kirim kode verifikasi');
    expect(server.masuk.single.$2['peran'], 'pembeli');
    expect(find.text('Kode 6 angka dikirim ke ra•••@jala.test.'), findsOneWidget);
    // Kode hanya ada di email.
    expect(find.text('123456'), findsNothing);

    await t.enterText(find.byType(TextField), '000000');
    await ketuk(t, 'Verifikasi');
    expect(find.text('Kode salah atau sudah tidak berlaku.'), findsOneWidget);

    server.rute['/otp/kirim-ulang'] = (_) => (429, {'message': 'Tunggu 40 detik sebelum meminta kode lagi.'});
    await ketuk(t, 'Kirim ulang kode');
    expect(find.text('Tunggu 40 detik sebelum meminta kode lagi.'), findsOneWidget);

    await t.enterText(find.byType(TextField), '123456');
    await ketuk(t, 'Verifikasi');
    await ketuk(t, 'Profil');
    expect(find.text('Pembeli. Akun demo'), findsOneWidget);
  });

  testWidgets('akun belum terverifikasi dibawa ke OTP saat masuk', (t) async {
    server.rute['/masuk'] = (_) => (403, {'message': 'Akunmu belum diverifikasi.', ...otp});
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Sudah punya akun');
    await masuk(t);
    expect(find.text('Cek emailmu'), findsOneWidget);
  });

  testWidgets('lupa sandi mengirim email lalu kembali ke Masuk', (t) async {
    server.rute['/lupa-sandi'] = (_) => (200, {'message': 'Jika email itu terdaftar, tautan sudah dikirim.'});
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Sudah punya akun');
    await ketuk(t, 'Lupa kata sandi?');
    await ketuk(t, 'Email terdaftar');
    expect(t.testTextInput.isVisible, isTrue, reason: 'label ikut memindahkan fokus');
    await t.enterText(find.byType(TextField), 'pembeli@jala.test');
    await ketuk(t, 'Kirim tautan');
    expect(find.text('Lupa kata sandi?'), findsOneWidget);
    expect(find.textContaining('tautan sudah dikirim'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });
}

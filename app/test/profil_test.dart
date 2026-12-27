import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/fitur/profil/profil.dart';
import 'package:jala/inti/peran.dart';
import 'package:jala/inti/tema.dart';

import 'alat_uji.dart';

void main() {
  late ServerUji server;
  late PenyimpananUji simpan;

  setUp(() {
    server = ServerUji();
    simpan = PenyimpananUji({'token': 'token-pembeli', 'peran': 'pembeli'});
    server.rute['/saya'] = (_) => (200, {'user': akun()['user']});
    server.rute['/keluar'] = (_) => (200, {'message': 'ok'});
  });

  test('inisial avatar', () {
    expect(
      [
        for (final n in ['Warung Apip', 'H. Bahar', 'Koperasi Tani Makmur', 'Apip']) inisial(n),
      ],
      ['WA', 'HB', 'TM', 'A'],
    );
  });

  testWidgets('sesi tersimpan langsung membuka profil', (t) async {
    await bukaAplikasi(t, server, simpan);
    expect(find.text('Warung Apip'), findsOneWidget);
  });

  testWidgets('token kedaluwarsa mengembalikan ke splash', (t) async {
    server.rute['/saya'] = (_) => (401, {'message': 'Unauthenticated.'});
    await bukaAplikasi(t, server, simpan);
    expect(find.text('Mulai'), findsOneWidget);
    expect(simpan.isi, isEmpty);
  });

  testWidgets('gagal memuat bisa dicoba lagi, dan tetap bisa keluar', (t) async {
    server.mati = true;
    await bukaAplikasi(t, server, simpan);
    expect(find.text('Belum bisa dimuat'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
    server.mati = false;
    await ketuk(t, 'Coba lagi');
    expect(find.text('Warung Apip'), findsOneWidget);
  });

  testWidgets('keluar meminta konfirmasi, lalu menghapus sesi', (t) async {
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Keluar');
    expect(simpan.isi, isNotEmpty);
    await ketuk(t, 'Keluar');
    expect(find.text('Mulai'), findsOneWidget);
    expect(simpan.isi, isEmpty);
    expect(server.masuk.last.$1, '/keluar');
  });

  testWidgets('ganti peran membuka pilih peran', (t) async {
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Ganti peran');
    await ketuk(t, 'Lanjut');
    expect(find.text('Kamu masuk sebagai apa?'), findsOneWidget);
  });

  testWidgets('mode gelap dan kurangi transparansi berfungsi dan tersimpan', (t) async {
    await bukaAplikasi(t, server, simpan);
    expect(find.byType(BackdropFilter), findsWidgets);
    await ketuk(t, 'Pengaturan');
    await ketuk(t, 'Gelap');
    await ketuk(t, 'Kurangi transparansi');
    expect(find.byType(BackdropFilter), findsNothing);
    expect(simpan.isi['gelap'], '1');
    expect(simpan.isi['solid'], '1');

    await bukaAplikasi(t, server, simpan);
    expect(Theme.of(t.element(find.text('Warung Apip'))).scaffoldBackgroundColor, WarnaJala.gelap.latar);
  });

  testWidgets('setiap tab membuka layar yang ada', (t) async {
    for (final peran in Peran.values) {
      expect(tabUntuk(peran), isNotEmpty);
      simpan = PenyimpananUji({'token': 'x', 'peran': peran.name});
      await bukaAplikasi(t, server, simpan);
      for (final tab in tabUntuk(peran)) {
        await ketuk(t, tab.label);
        expect(find.textContaining('Page Not Found'), findsNothing);
      }
    }
  });
}

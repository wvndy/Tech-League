import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/inti/format.dart';
import 'package:jala/inti/peran.dart';
import 'package:jala/inti/tema.dart';
import 'package:jala/komponen/kaca.dart';

import 'alat_uji.dart';

void main() {
  late ServerUji server;
  late PenyimpananUji simpan;

  setUp(() {
    server = ServerUji();
    simpan = PenyimpananUji({'token': 'token-petani', 'peran': 'petani'});
    server.rute['/saya'] = (_) => (200, {'user': akun()['user']});
    server.rute['/keluar'] = (_) => (200, {'message': 'ok'});
  });

  Future<void> bukaProfil(WidgetTester t) async {
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Profil');
  }

  test('inisial avatar', () {
    expect(
      [
        for (final n in ['Warung Apip', 'H. Bahar', 'Koperasi Tani Makmur', 'Apip']) inisialNama(n),
      ],
      ['WA', 'HB', 'TM', 'A'],
    );
  });

  testWidgets('sesi tersimpan langsung membuka tab penjual', (t) async {
    await bukaProfil(t);
    expect(find.text('Warung Apip'), findsOneWidget);
  });

  testWidgets('penjual mengubah ongkos antar', (t) async {
    var ongkir = 12000;
    server.rute['/saya'] = (_) => (200, {'user': {...akun()['user'] as Map<String, dynamic>, 'ongkir': ongkir}});
    server.rute['/penjual/ongkir'] = (isi) {
      ongkir = isi['ongkir'] as int;
      return (200, {'ongkir': ongkir});
    };
    await bukaProfil(t);
    expect(find.text('Rp12.000'), findsOneWidget);

    await ketuk(t, 'Ongkos antar');
    await t.enterText(find.byType(TextField), '900000');
    await ketuk(t, 'Simpan');
    expect(find.text('Isi angka 0 sampai 200.000'), findsOneWidget);
    await t.enterText(find.byType(TextField), '15.000');
    await ketuk(t, 'Simpan');
    expect(ongkir, 15000);
    expect(find.text('Rp15.000'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('token kedaluwarsa mengembalikan ke splash', (t) async {
    server.rute['/saya'] = (_) => (401, {'message': 'Unauthenticated.'});
    await bukaProfil(t);
    expect(find.text('Mulai'), findsOneWidget);
    expect(simpan.isi, isEmpty);
  });

  testWidgets('gagal memuat bisa dicoba lagi, dan tetap bisa keluar', (t) async {
    server.mati = true;
    await bukaProfil(t);
    expect(find.text('Belum bisa dimuat'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
    server.mati = false;
    await ketuk(t, 'Coba lagi');
    expect(find.text('Warung Apip'), findsOneWidget);
  });

  testWidgets('keluar meminta konfirmasi, lalu menghapus sesi', (t) async {
    await bukaProfil(t);
    await ketuk(t, 'Keluar');
    expect(simpan.isi, isNotEmpty);
    await ketuk(t, 'Keluar');
    expect(find.text('Mulai'), findsOneWidget);
    expect(simpan.isi, isEmpty);
    expect(server.masuk.last.$1, '/keluar');
  });

  testWidgets('ganti peran membuka pilih peran', (t) async {
    await bukaProfil(t);
    await ketuk(t, 'Ganti peran');
    await ketuk(t, 'Lanjut');
    expect(find.text('Kamu masuk sebagai apa?'), findsOneWidget);
  });

  testWidgets('mode gelap dan kurangi transparansi berfungsi dan tersimpan', (t) async {
    await bukaProfil(t);
    expect(find.byType(LensaKaca), findsWidgets);
    await ketuk(t, 'Pengaturan');
    await ketuk(t, 'Gelap');
    await ketuk(t, 'Kurangi transparansi');
    expect(find.byType(LensaKaca), findsNothing);
    expect(simpan.isi['gelap'], '1');
    expect(simpan.isi['solid'], '1');

    await bukaProfil(t);
    expect(Theme.of(t.element(find.text('Warung Apip'))).scaffoldBackgroundColor, WarnaJala.gelap.latar);
  });

  testWidgets('setiap tab membuka layar yang ada', (t) async {
    for (final peran in Peran.values) {
      expect(tabUntuk(peran), isNotEmpty);
      simpan = PenyimpananUji({'token': 'x', 'peran': peran.name});
      await bukaProfil(t);
      for (final tab in tabUntuk(peran)) {
        await ketuk(t, tab.label);
        expect(find.textContaining('Page Not Found'), findsNothing);
      }
    }
  });
}

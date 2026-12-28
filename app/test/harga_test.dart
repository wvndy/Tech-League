import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

void main() {
  testWidgets('riwayat harga menampilkan acuan asli dan memasang pengingat', (t) async {
    var diingatkan = false;
    final server = ServerUji();
    server.rute['/saya'] = (_) => (200, {'user': akun()['user']});
    server.rute['/harga/riwayat'] = (_) => (
      200,
      {
        'pilihan': ['Cabai Rawit'],
        'komoditas': 'Cabai Rawit',
        'harga': 56000,
        'acuan': 88000,
        'sumber': 'Panel Harga Badan Pangan Nasional, Kepulauan Riau',
        'riwayat': [
          {'tanggal': '27 Des', 'harga': 86000},
          {'tanggal': '28 Des', 'harga': 88000},
        ],
        'diingatkan': diingatkan,
      },
    );
    server.rute['/harga/pengingat'] = (k) {
      diingatkan = k['nyala'] as bool;
      return (200, {'diingatkan': diingatkan});
    };
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-pembeli', 'peran': 'pembeli'}));

    await ketuk(t, 'Profil');
    await t.scrollUntilVisible(find.text('Riwayat harga'), 200, scrollable: find.byType(Scrollable).first);
    await ketuk(t, 'Riwayat harga');
    expect(find.text('36% di bawah acuan'), findsOneWidget);
    expect(find.text('Rp86.000'), findsOneWidget);

    await ketuk(t, 'Kabari saat turun 5%');
    expect(server.masuk.lastWhere((m) => m.$1 == '/harga/pengingat').$2, {'komoditas': 'Cabai Rawit', 'nyala': true});
    expect(find.text('Pengingat aktif'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });
}

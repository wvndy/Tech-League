import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

void main() {
  testWidgets('dari profil, pembeli membaca dan mengirim pesan', (t) async {
    final pesan = <Map<String, dynamic>>[
      {'id': 1, 'isi': 'Siap, saya kemas sekarang.', 'saya': false, 'disembunyikan': false},
    ];
    Map<String, dynamic> isi() => {'nama': 'H. Bahar', 'keterangan': 'Nelayan, Barelang, Batam', 'pesan': pesan};
    final server = ServerUji();
    server.rute['/saya'] = (_) => (200, {'user': akun()['user']});
    server.rute['/obrolan'] = (_) => (
      200,
      {
        'data': [
          {'id': 3, 'nama': 'H. Bahar', 'terakhir': 'Siap, saya kemas sekarang.', 'waktu': '09.12', 'baru': 1},
        ],
      },
    );
    server.rute['/obrolan/3'] = (_) => (200, isi());
    server.rute['/obrolan/3/pesan'] = (k) {
      pesan.add({'id': 2, 'isi': k['isi'], 'saya': true, 'disembunyikan': false});
      return (200, isi());
    };
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-pembeli', 'peran': 'pembeli'}));

    await ketuk(t, 'Profil');
    await ketuk(t, 'Chat penjual');
    expect(find.text('1 baru'), findsOneWidget);
    await ketuk(t, 'H. Bahar');
    expect(find.text('Nelayan, Barelang, Batam'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'Saya ambil 2 kg.');
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Kirim'));
    await t.pumpAndSettle();
    expect(server.masuk.lastWhere((m) => m.$1 == '/obrolan/3/pesan').$2, {'isi': 'Saya ambil 2 kg.'});
    expect(find.text('Saya ambil 2 kg.'), findsOneWidget);
  });
}

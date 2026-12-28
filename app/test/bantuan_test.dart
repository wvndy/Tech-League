import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

void main() {
  testWidgets('bantuan menjawab, menyaring, dan menghubungi admin', (t) async {
    final server = ServerUji();
    server.rute['/saya'] = (_) => (200, {'user': akun()['user']});
    server.rute['/obrolan'] = (_) => (201, {'id': 9});
    server.rute['/obrolan/9'] = (_) => (200, {'nama': 'Admin JALA', 'keterangan': 'Bantuan dan laporan', 'pesan': []});
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-pembeli', 'peran': 'pembeli'}));

    await ketuk(t, 'Profil');
    await t.scrollUntilVisible(find.text('Bantuan'), 200, scrollable: find.byType(Scrollable).first);
    await ketuk(t, 'Bantuan');
    await ketuk(t, 'Dari mana harga acuan?');
    expect(find.textContaining('Badan Pangan Nasional'), findsOneWidget);
    Navigator.of(t.element(find.textContaining('Badan Pangan Nasional'))).pop();
    await t.pumpAndSettle();

    await t.enterText(find.byType(TextField), 'segar');
    await t.pumpAndSettle();
    expect(find.text('Barang tiba tidak segar'), findsOneWidget);
    expect(find.text('Dari mana harga acuan?'), findsNothing);

    await ketuk(t, 'Hubungi admin');
    expect(server.masuk.lastWhere((m) => m.$1 == '/obrolan').$2, {'admin': true});
    expect(find.text('Admin JALA'), findsOneWidget);
  });
}

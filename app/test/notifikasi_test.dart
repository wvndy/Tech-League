import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

Map<String, dynamic> _kabar({bool baru = true}) => {
  'baru': baru ? 1 : 0,
  'data': [
    {'id': 5, 'ikon': 'truck', 'judul': 'Pesananmu di jalan', 'isi': 'H. Bahar sedang mengantar JLA-1.', 'waktu': '09.12', 'baru': baru, 'tujuan': null},
  ],
};

void main() {
  testWidgets('lonceng membuka notifikasi dan menandai semua dibaca', (t) async {
    final server = ServerUji();
    server.rute['/pemberitahuan'] = (_) => (200, _kabar());
    server.rute['/pemberitahuan/dibaca'] = (_) => (200, _kabar(baru: false));
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-pembeli', 'peran': 'pembeli'}));

    await t.tap(find.bySemanticsLabel('Notifikasi, 1 baru'));
    await t.pumpAndSettle();
    expect(find.text('Pesananmu di jalan'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);

    server.rute['/pemberitahuan'] = (_) => (200, _kabar(baru: false));
    await ketuk(t, 'Tandai semua dibaca');
    expect(server.masuk.any((m) => m.$1 == '/pemberitahuan/dibaca'), isTrue);
    expect(find.text('Baru'), findsNothing);
    expect(find.text('Tandai semua dibaca'), findsNothing);
  });
}

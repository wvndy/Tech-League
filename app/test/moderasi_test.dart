import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

void main() {
  testWidgets('admin menyembunyikan konten yang dilaporkan', (t) async {
    var ada = true;
    Map<String, dynamic> antrean() => {
      'produk': [if (ada) {'id': 4, 'alasan': 'Harga menyesatkan', 'pelapor': 3, 'isi': 'Cabai Rawit, Pak Darman'}],
      'ulasan': [],
      'chat': [],
    };
    final server = ServerUji();
    server.rute['/admin/kasus'] = (_) => (200, {'data': [], 'diarahkan': [], 'tindakan': 0, 'ringkas': {}});
    server.rute['/admin/moderasi'] = (k) {
      if (k['keputusan'] != null) ada = false;
      return (200, antrean());
    };
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-admin', 'peran': 'admin'}));

    await ketuk(t, 'Moderasi');
    expect(find.text('Listing 1'), findsOneWidget);
    expect(find.text('Harga menyesatkan'), findsOneWidget);

    await ketuk(t, 'Sembunyikan');
    expect(server.masuk.lastWhere((m) => m.$1 == '/admin/moderasi' && m.$2.isNotEmpty).$2, {'jenis': 'produk', 'id': 4, 'keputusan': 'sembunyikan'});
    expect(find.text('Antrean kosong'), findsOneWidget);
    await t.pump(const Duration(seconds: 4)); // Tunggu pesan singkat hilang.
  });
}

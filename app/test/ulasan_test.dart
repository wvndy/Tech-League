import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

Map<String, dynamic> _pesanan({int? bintang}) => {
  'id': 7,
  'kode': 'JLA-7',
  'status': 'selesai',
  'label': 'Selesai',
  'dibuat': 'Hari ini',
  'tiba': 'Jumat 1 Jan, 07.00 sampai 09.00',
  'alamat': 'Jalan Uji 1',
  'kurir': 'Diantar penjual',
  'item': [
    {'id': 11, 'penjual': 'Pak Darman', 'bintang': bintang, 'nama': 'Cabai Rawit', 'jumlah': 2, 'satuan': 'kg', 'subtotal': 112000, 'kategori': 'sayur', 'foto': null},
  ],
  'subtotal': 112000,
  'ongkir': 12000,
  'biaya_layanan': 2000,
  'total': 126000,
  'metode': 'DANA',
  'bayar_sebelum': null,
  'dibayar_pada': '28 Des, 09.00',
  'selesai_pada': '28 Des, 11.00',
  'pengiriman': [],
  'dilaporkan': false,
  'pilihan_bayar': [],
};

void main() {
  testWidgets('pesanan selesai bisa diberi bintang dan cerita', (t) async {
    int? bintang;
    final server = ServerUji();
    server.rute['/pesanan'] = (_) => (200, {'data': [_pesanan(bintang: bintang)]});
    server.rute['/pesanan/7'] = (_) => (200, {'data': _pesanan(bintang: bintang)});
    server.rute['/pesanan/7/ulasan'] = (k) {
      bintang = k['bintang'] as int;
      return (200, {'data': _pesanan(bintang: bintang)});
    };
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-pembeli', 'peran': 'pembeli'}));

    await ketuk(t, 'Pesanan');
    await ketuk(t, 'Beri ulasan');
    expect(find.text('Cabai Rawit dari Pak Darman'), findsOneWidget);
    expect(find.text('Pilih bintang dulu'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('4 bintang'));
    await t.pumpAndSettle();
    await ketuk(t, 'Segar');
    await ketuk(t, 'Kirim ulasan');
    expect(server.masuk.lastWhere((m) => m.$1 == '/pesanan/7/ulasan').$2, {'item_id': 11, 'bintang': 4, 'label': ['Segar'], 'isi': ''});
    expect(find.text('Beri ulasan'), findsNothing);
    await t.pump(const Duration(seconds: 4)); // Tunggu pesan singkat hilang.
  });
}

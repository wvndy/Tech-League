import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

const _label = {
  'menunggu_pembayaran': 'Belum dibayar',
  'dibayar': 'Dibayar',
  'diproses': 'Diproses',
  'dikirim': 'Dikirim',
  'tiba': 'Tiba',
  'selesai': 'Selesai',
  'dibatalkan': 'Dibatalkan',
  'dikembalikan': 'Dana kembali',
};
const _telur = {'nama': 'Telur Ayam Negeri', 'satuan': 'kg', 'jumlah': 5, 'subtotal': 137500};

Map<String, dynamic> pesanan(String status, {int id = 7, bool dilaporkan = false}) {
  final dibayar = status != 'menunggu_pembayaran' && status != 'dibatalkan';
  return {
    'id': id,
    'kode': 'JLA-2812-ABC$id',
    'status': status,
    'label': _label[status],
    'dibuat': 'Hari ini',
    'tiba': 'Selasa 29 Des, 07.00 sampai 09.00',
    'alamat': 'Jl. Contoh 1, Batam',
    'kurir': 'Kurir reguler',
    'item': [
      {..._telur, 'kategori': 'pokok', 'foto': null},
    ],
    'subtotal': 137500,
    'ongkir': 8000,
    'biaya_layanan': 2000,
    'total': 147500,
    'metode': dibayar ? 'DANA' : null,
    'bayar_sebelum': '10.30',
    'dibayar_pada': dibayar ? '28 Des, 10.05' : null,
    'selesai_pada': status == 'selesai' || status == 'dikembalikan' ? '28 Des, 11.00' : null,
    'dilaporkan': dilaporkan,
    'pengiriman': [
      {'penjual': 'Koperasi Tani Makmur', 'resi': null, 'dikirim_pada': null, 'tiba_pada': null},
    ],
    'pilihan_bayar': [
      if (status == 'menunggu_pembayaran') ...[
        {'kode': 'dana', 'nama': 'DANA', 'keterangan': 'Dompet digital'},
        {'kode': 'ovo', 'nama': 'OVO', 'keterangan': 'Belum terhubung'},
      ],
    ],
  };
}

Map<String, dynamic> checkout(Map<String, dynamic> isi) {
  final dingin = isi['kurir'] == 'dingin';
  final sore = isi['slot'] == 'sore';
  return {
    'tanggal': '2026-12-29',
    'slot': sore ? 'sore' : 'pagi',
    'kurir': dingin ? 'dingin' : 'reguler',
    'waktu': 'Selasa 29 Des, ${sore ? '15.00 sampai 17.00' : '07.00 sampai 09.00'}',
    'item': [_telur],
    'subtotal': 137500,
    'ongkir': dingin ? 12000 : 8000,
    'biaya_layanan': 2000,
    'hemat': 0,
    'total': dingin ? 151500 : 147500,
    'pilihan_waktu': [
      {'tanggal': '2026-12-29', 'slot': 'pagi', 'label': 'Selasa 29 Des, 07.00 sampai 09.00'},
      {'tanggal': '2026-12-29', 'slot': 'sore', 'label': 'Selasa 29 Des, 15.00 sampai 17.00'},
    ],
    'pilihan_kurir': [
      {'kode': 'dingin', 'nama': 'Kurir pendingin JALA', 'keterangan': 'Diantar terpisah per penjual', 'ongkir': 12000, 'bisa': true},
      {'kode': 'kargo', 'nama': 'Kargo pendingin gabungan', 'keterangan': 'Kargo gabungan minimal 20 kg.', 'ongkir': 35000, 'bisa': false},
      {'kode': 'reguler', 'nama': 'Kurir reguler', 'keterangan': 'Tanpa pendingin, per penjual', 'ongkir': 8000, 'bisa': true},
    ],
  };
}

void main() {
  late ServerUji server;
  late PenyimpananUji simpan;
  late String status;

  setUp(() {
    server = ServerUji();
    simpan = PenyimpananUji({'token': 'x', 'peran': 'pembeli'});
    status = 'menunggu_pembayaran';
    server.rute['/checkout'] = (isi) => (200, checkout(isi));
    server.rute['/pesanan/7'] = (_) => (200, {'data': pesanan(status)});
    server.rute['/alamat'] = (_) => (
      200,
      {
        'alamat': [
          {'id': 1, 'nama': 'Warung Apip', 'alamat': 'Jl. Contoh 1, Batam', 'patokan': null, 'utama': true},
        ],
      },
    );
    server.rute['/keranjang'] = (_) => (
      200,
      {
        'item': [
          {'produk': produkUji(1, 'Telur Ayam Negeri', harga: 27500, acuan: 29000, kategori: 'pokok'), 'jumlah': 5, 'subtotal': 137500, 'masalah': null},
        ],
        'subtotal': 137500,
        'hemat': 7500,
      },
    );
  });

  List<Map<String, dynamic>> ke(String jalur) => [
    for (final m in server.masuk)
      if (m.$1 == jalur) m.$2,
  ];

  /// Daftar pesanan selalu berisi satu pesanan dengan [status] terkini.
  void adaPesanan() => server.rute['/pesanan'] = (_) => (
    200,
    {
      'data': [pesanan(status)],
    },
  );

  Future<void> bukaCheckout(WidgetTester t) async {
    await bukaAplikasi(t, server, simpan);
    await t.tap(find.bySemanticsLabel('Keranjang, 1 barang'));
    await t.pumpAndSettle();
    await ketuk(t, 'Checkout Rp137.500');
  }

  Future<void> bukaPesanan(WidgetTester t, String s) async {
    status = s;
    adaPesanan();
    await bukaAplikasi(t, server, simpan, foto: _png);
    await ketuk(t, 'Pesanan');
  }

  testWidgets('checkout sampai dibayar, dengan waktu dan kurir pilihan', (t) async {
    server.rute['/pesanan'] = (isi) => isi['total'] == null ? (200, {'data': []}) : (201, {'data': pesanan(status)});
    server.rute['/pesanan/7/bayar'] = (isi) {
      if (isi['metode'] == 'ovo') return (422, {'message': 'OVO belum terhubung, jadi pembayaran tidak diproses.'});
      status = 'dibayar';
      return (200, {'data': pesanan(status)});
    };

    await bukaCheckout(t);
    expect(find.text('Rp147.500'), findsOneWidget);
    expect(find.textContaining('Simulasi'), findsOneWidget);

    await ketuk(t, 'Selasa 29 Des');
    await ketuk(t, 'Selasa 29 Des, 15.00 sampai 17.00');
    expect(find.text('Pukul 15.00 sampai 17.00'), findsOneWidget);

    await ketuk(t, 'Kurir reguler');
    await ketuk(t, 'Kargo pendingin gabungan, Rp35.000');
    expect(find.text('Pilih pengiriman'), findsOneWidget, reason: 'kurir yang tidak memenuhi syarat tidak bisa dipilih');
    await ketuk(t, 'Kurir pendingin JALA, Rp12.000');
    expect(find.text('Rp151.500'), findsOneWidget);

    await ketuk(t, 'Pilih pembayaran');
    expect(ke('/pesanan').lastWhere((m) => (m as Map).isNotEmpty), {'tanggal': '2026-12-29', 'slot': 'sore', 'kurir': 'dingin', 'total': 151500});
    expect(find.text('Simulasi. Bayar sebelum 10.30.'), findsOneWidget);

    await ketuk(t, 'OVO');
    await ketuk(t, 'Bayar Rp147.500');
    expect(find.textContaining('OVO belum terhubung'), findsOneWidget);

    await ketuk(t, 'DANA');
    expect(find.textContaining('OVO belum terhubung'), findsNothing);
    await ketuk(t, 'Bayar Rp147.500');
    expect(ke('/pesanan/7/bayar').last, {'metode': 'dana', 'total': 147500});
    expect(find.text('Tiba Selasa 29 Des'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));

    // Kembali menuju daftar pesanan, bukan ke checkout.
    await t.tap(find.bySemanticsLabel('Kembali'));
    await t.pumpAndSettle();
    expect(find.text('Berjalan'), findsOneWidget);
  });

  testWidgets('harga yang berubah saat checkout menampilkan alasannya', (t) async {
    server.rute['/pesanan'] = (isi) => isi['total'] == null ? (200, {'data': []}) : (409, {'message': 'Harga atau isi keranjang berubah.'});
    await bukaCheckout(t);
    await ketuk(t, 'Pilih pembayaran');
    expect(find.text('Harga atau isi keranjang berubah.'), findsOneWidget);
    expect(find.text('Checkout'), findsOneWidget);
    expect(ke('/checkout').length, greaterThan(1), reason: 'rincian dihitung ulang');
  });

  testWidgets('tanpa alamat, pesanan belum bisa dibuat', (t) async {
    server.rute['/alamat'] = (_) => (200, {'alamat': []});
    await bukaCheckout(t);
    await ketuk(t, 'Pilih pembayaran');
    expect(ke('/pesanan').where((i) => i.containsKey('total')), isEmpty);
    await ketuk(t, 'Tambah alamat');
    expect(find.text('Belum ada alamat'), findsOneWidget);
  });

  testWidgets('kurir simulasi dimajukan sampai tiba lalu barang dikonfirmasi dengan foto', (t) async {
    server.rute['/pesanan/7/simulasi-kurir'] = (_) {
      status = 'tiba';
      return (200, {'data': pesanan(status)});
    };
    server.rute['/pesanan/7/terima'] = (_) {
      status = 'selesai';
      return (200, {'data': pesanan(status)});
    };
    await bukaPesanan(t, 'dikirim');
    await ketuk(t, 'Lacak');
    expect(find.text('Konfirmasi setelah barang tiba'), findsOneWidget);
    await ketuk(t, 'Majukan kurir simulasi');
    expect(ke('/pesanan/7/simulasi-kurir').single, {'dari': 'dikirim'});
    expect(find.text('Barang sudah tiba'), findsOneWidget);
    expect(find.text('Majukan kurir simulasi'), findsNothing);

    await ketuk(t, 'Periksa dan konfirmasi');
    await ketuk(t, 'Ambil foto dulu');
    await ketuk(t, 'Foto barang yang diterima');
    await ketuk(t, 'Masih dingin');
    await ketuk(t, 'Periksa kondisi barang dulu');
    expect(ke('/pesanan/7/terima'), isEmpty, reason: 'berat belum diperiksa');
    await ketuk(t, 'Berat sesuai');
    await ketuk(t, 'Konfirmasi barang diterima');
    expect(ke('/pesanan/7/terima').single, {'dingin': '1', 'berat': '1', 'foto': _png.length});
    expect(find.text('Pesanan selesai'), findsWidgets);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('beranda menampilkan pesanan berjalan dan riwayat bisa disaring', (t) async {
    status = 'menunggu_pembayaran';
    adaPesanan();
    await bukaAplikasi(t, server, simpan);
    expect(ke('/pesanan').single, {'status': 'berjalan'});
    expect(find.text('Bayar sebelum 10.30'), findsOneWidget);
    await ketuk(t, 'Pesanan');
    expect(find.text('Belum dibayar'), findsOneWidget);
    await ketuk(t, 'Selesai');
    expect(ke('/pesanan').last, {'status': 'selesai'});
    await ketuk(t, 'Bayar');
    expect(find.text('Pembayaran'), findsOneWidget);
  });

  testWidgets('pesanan batal tidak bisa dibayar, tetapi bisa dibeli lagi', (t) async {
    server.rute['/pesanan/7/beli-lagi'] = (_) => (200, {'masuk': 1, 'semua': 1});
    await bukaPesanan(t, 'dibatalkan');
    expect(find.text('Bayar'), findsNothing);
    await ketuk(t, 'Beli lagi');
    expect(ke('/pesanan/7/beli-lagi').length, 1);
    expect(find.text('Keranjang'), findsOneWidget);
  });

  testWidgets('daftar kosong, gagal, dan huruf besar tetap rapi', (t) async {
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Pesanan');
    expect(find.text('Tidak ada pesanan'), findsOneWidget);

    server.mati = true;
    await ketuk(t, 'Berjalan');
    await ketuk(t, 'Selesai');
    expect(find.text('Belum bisa dimuat'), findsOneWidget);
    server.mati = false;

    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    status = 'dikirim';
    adaPesanan();
    await ketuk(t, 'Coba lagi');
    await ketuk(t, 'Lacak');
    expect(t.takeException(), isNull);
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/fitur/penjual/listing/bahan.dart';

import 'alat_uji.dart';

/// PNG 1x1.
final foto = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

class PerekamUji implements Perekam {
  PerekamUji({this.boleh = true});

  final bool boleh;

  @override
  Future<bool> mulai() async => boleh;
  @override
  Stream<double> get volume => Stream.fromIterable([.2, .9, .4]);
  @override
  Future<Uint8List?> selesai() async => Uint8List(12);
  @override
  Future<void> tutup() async {}
}

const ucapan = 'Selar kuning, kira-kira 30, ditangkap tadi subuh di Barelang.';

Map<String, dynamic> draf({int harga = 33000}) => {
  'id': 'a1',
  'komoditas': 'Selar Kuning',
  'kategori': 'ikan',
  'asal_usul': 'Ditangkap 28 Des, subuh, Barelang',
  'stok': 30,
  'penyimpanan': 'Es penuh',
  'hari_layak': 3,
  'harga': harga,
  'harga_saran': 33000,
  'harga_min': 22000,
  'harga_maks': 46000,
  'hasil': harga * 30,
  'acuan': {'harga': 36000, 'sumber': 'Data contoh', 'tanggal': '28 Des 2026', 'is_contoh': true},
};

const duaTanya = [
  {
    'teks': '30 itu dalam satuan apa?',
    'pilihan': ['Kilogram', 'Peti, isi 10 kg'],
  },
  {
    'teks': 'Disimpan di mana?',
    'pilihan': ['Es penuh, layak 3 hari', 'Tanpa es, layak 1 hari'],
  },
];

Map<String, dynamic> run(String status, {List<Map<String, Object>> tanya = const [], Map<String, dynamic>? listing, String? gagal}) => {
  'data': {
    'id': 'r1',
    'status': status,
    'masukan': ucapan,
    'langkah': [
      {'id': 1, 'tool': 'baca_foto', 'judul': 'Mengenali foto', 'ringkasan': 'ikan selar', 'status': 'selesai'},
    ],
    'riwayat': <Object>[],
    'pertanyaan': tanya,
    'alasan_gagal': gagal,
    'produk_id': null,
    'draf': null,
    'jawaban': null,
    'listing': listing,
  },
};

void main() {
  late ServerUji server;

  setUp(() {
    server = ServerUji();
    server.rute.addAll({
      '/saya': (_) => (200, {'user': akun('nelayan')['user']}),
      '/penjual/beranda': (_) => (
        200,
        {
          'nama': 'H. Bahar',
          'penawaran': null,
          'kirim': <Object>[],
          'produk': <Object>[],
          'pemberitahuan': <Object>[],
          'uang': {'cair': 0, 'ditahan': 0},
        },
      ),
      '/penjual/produk': (_) => (
        200,
        {
          'data': [produkUji(20, 'Selar Kuning', harga: 33000, acuan: 36000, stok: 30)],
        },
      ),
      '/penjual/listing/nilai': (_) => (201, run('butuh_jawaban', tanya: duaTanya)),
      '/agent/runs/r1/jawab': (_) => (200, run('menunggu_persetujuan', listing: draf())),
      '/approvals/a1/setujui': (_) => (200, run('disetujui', listing: draf())),
      '/approvals/a1/tolak': (_) => (200, run('ditolak', listing: draf())),
    });
  });

  List<Map<String, dynamic>> ke(String jalur) => [
    for (final m in server.masuk)
      if (m.$1 == jalur) m.$2,
  ];

  Future<void> buka(WidgetTester t, {bool mikrofon = true}) async {
    await bukaAplikasi(
      t,
      server,
      PenyimpananUji({'token': 'x', 'peran': 'nelayan'}),
      foto: foto,
      perekam: PerekamUji(boleh: mikrofon),
    );
    await ketuk(t, 'AI');
  }

  Future<void> ambilFoto(WidgetTester t) async {
    await ketuk(t, 'Tekan untuk mengambil foto');
    await ketuk(t, 'Buka kamera');
  }

  Future<void> rekam(WidgetTester t) async {
    await t.tap(find.bySemanticsLabel('Rekam suara'));
    await t.pumpAndSettle();
    expect(find.text('Mendengarkan. Tekan lagi untuk selesai.'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Selesai merekam'));
    await t.pumpAndSettle();
  }

  Future<void> sampaiDraf(WidgetTester t) async {
    await buka(t);
    await ambilFoto(t);
    await rekam(t);
    await ketuk(t, 'Baca foto dan suara');
    await ketuk(t, 'Kilogram');
    await ketuk(t, 'Es penuh');
    await ketuk(t, 'Susun draf');
    expect(find.text('Periksa draf listing'), findsOneWidget);
  }

  testWidgets('foto dan suara, dua pertanyaan, ubah harga, lalu terbit', (t) async {
    await buka(t);
    await ketuk(t, 'Ambil foto dulu');
    await ambilFoto(t);
    await ketuk(t, 'Ceritakan barangnya dulu');
    expect(ke('/penjual/listing/nilai'), isEmpty, reason: 'belum ada cerita');
    await rekam(t);
    await ketuk(t, 'Baca foto dan suara');
    expect(ke('/penjual/listing/nilai').single.keys, unorderedEquals(['foto', 'suara']));

    expect(find.text('Dua hal belum jelas'), findsOneWidget);
    expect(find.text('Layak 3 hari'), findsOneWidget);
    await ketuk(t, 'Kilogram');
    await ketuk(t, 'Jawab dua pertanyaan');
    expect(ke('/agent/runs/r1/jawab'), isEmpty, reason: 'penyimpanan belum dijawab');
    await ketuk(t, 'Es penuh');
    await ketuk(t, 'Susun draf');
    expect(ke('/agent/runs/r1/jawab').single['jawaban'], 'Kilogram. Es penuh, layak 3 hari');

    expect(find.text('Rp990.000'), findsOneWidget);
    expect(find.text('Harga saran'), findsOneWidget);
    server.rute['/penjual/approvals/a1/listing'] = (isi) => (200, run('menunggu_persetujuan', listing: draf(harga: isi['harga'] as int)));
    await t.tap(find.bySemanticsLabel('Tambah harga jual'));
    await t.pumpAndSettle();
    expect(find.text('Rp1.020.000'), findsOneWidget);
    expect(ke('/approvals/a1/setujui'), isEmpty);
    await ketuk(t, 'Terbitkan');
    expect(ke('/penjual/approvals/a1/listing').single['harga'], 34000);
    expect(ke('/approvals/a1/setujui').single['total'], 1020000);
    expect(find.text('Terbit. Selar Kuning tampil di katalog'), findsOneWidget);
    expect(find.text('Selar Kuning'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));

    await ketuk(t, 'AI');
    expect(find.text('Ambil foto dulu'), findsOneWidget, reason: 'listing berikutnya mulai dari kosong');
  });

  testWidgets('izin mikrofon ditolak pindah ke mengetik', (t) async {
    await buka(t, mikrofon: false);
    await ambilFoto(t);
    await t.tap(find.bySemanticsLabel('Rekam suara'));
    await t.pumpAndSettle();
    expect(find.text('Izin mikrofon ditolak. Ketik saja ceritanya.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Selar kuning 30 kg');
    await t.pumpAndSettle();
    await ketuk(t, 'Baca foto dan cerita');
    expect(ke('/penjual/listing/nilai').single, {'teks': 'Selar kuning 30 kg', 'foto': foto.length});
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('gagal kirim dan gagal agen tidak menghilangkan foto dan suara', (t) async {
    await buka(t);
    await ambilFoto(t);
    await rekam(t);
    server.mati = true;
    await ketuk(t, 'Baca foto dan suara');
    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);
    server.mati = false;
    server.rute['/penjual/listing/nilai'] = (_) => (201, run('gagal', gagal: 'Layanan AI sedang sibuk.'));
    await ketuk(t, 'Baca foto dan suara');
    expect(find.text('Layanan AI sedang sibuk.'), findsOneWidget);
    server.rute['/penjual/listing/nilai'] = (_) => (201, run('butuh_jawaban', tanya: duaTanya));
    await ketuk(t, 'Coba lagi');
    expect(find.text('Dua hal belum jelas'), findsOneWidget);
    expect(ke('/penjual/listing/nilai').last.keys, contains('suara'));
  });

  testWidgets('pertanyaan tanpa pilihan dijawab dengan tulisan', (t) async {
    server.rute['/penjual/listing/nilai'] = (_) => (
      201,
      run(
        'butuh_jawaban',
        tanya: [
          {'teks': 'Berapa jumlahnya?', 'pilihan': <String>[]},
        ],
      ),
    );
    await buka(t);
    await ambilFoto(t);
    await rekam(t);
    await ketuk(t, 'Baca foto dan suara');
    await t.enterText(find.byType(TextField).last, '30 kg');
    await t.pumpAndSettle();
    await ketuk(t, 'Susun draf');
    expect(ke('/agent/runs/r1/jawab').single['jawaban'], '30 kg');
  });

  testWidgets('jawaban di luar pilihan bisa ditulis', (t) async {
    await buka(t);
    await ambilFoto(t);
    await rekam(t);
    await ketuk(t, 'Baca foto dan suara');
    await ketuk(t, 'Kilogram');
    await t.enterText(find.byType(TextField).last, 'Di kotak pendingin');
    await t.pumpAndSettle();
    await ketuk(t, 'Susun draf');
    expect(ke('/agent/runs/r1/jawab').single['jawaban'], 'Kilogram. Di kotak pendingin');
  });

  testWidgets('draf bisa diubah lewat agen atau ditolak', (t) async {
    await sampaiDraf(t);
    server.rute['/penjual/listing/nilai'] = (_) => (201, run('menunggu_persetujuan', listing: draf()));
    await ketuk(t, 'Ubah');
    await t.enterText(find.byType(TextField).last, 'Jumlahnya 2 peti');
    await t.pumpAndSettle();
    await ketuk(t, 'Susun ulang');
    expect(ke('/penjual/listing/nilai').last, {'teks': 'Jumlahnya 2 peti', 'lanjutkan': 'r1'});
    if (find.text('Periksa draf').evaluate().isNotEmpty) await ketuk(t, 'Periksa draf');
    await t.scrollUntilVisible(find.text('Tolak draf'), 200, scrollable: find.byType(Scrollable).first);
    await ketuk(t, 'Tolak draf');
    expect(find.text('Draf ditolak. Tidak ada produk yang terbit.'), findsOneWidget);
    expect(ke('/approvals/a1/setujui'), isEmpty);
  });

  testWidgets('penolakan server saat terbit tampil di draf', (t) async {
    await sampaiDraf(t);
    server.rute['/approvals/a1/setujui'] = (_) =>
        (409, {...run('menunggu_persetujuan', listing: draf()), 'message': 'Harga acuan berubah sejak draf dibuat. Periksa lagi harganya sebelum terbit.'});
    await ketuk(t, 'Terbitkan');
    expect(find.textContaining('Harga acuan berubah').hitTestable(), findsOneWidget);
    expect(find.text('Periksa draf listing'), findsOneWidget);
  });

  testWidgets('huruf besar dan HP sempit tidak meluber', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await sampaiDraf(t);
    t.view.physicalSize = const Size(320 * 3, 640 * 3);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}

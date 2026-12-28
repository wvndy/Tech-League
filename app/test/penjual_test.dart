import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/fitur/penjual/penjual_ui.dart';
import 'package:jala/inti/format.dart';

import 'alat_uji.dart';

Map<String, dynamic> tawaran(int id, String pembeli, int jumlah, int harga, {String status = 'menunggu', int? balik}) => {
  'id': id,
  'pembeli': pembeli,
  'jumlah': jumlah,
  'harga': harga,
  'harga_balik': balik,
  'kali_belanja': 9,
  'rating': 4.7,
  'status': status,
};

final rawit = produkUji(9, 'Cabai Rawit', harga: 56000, acuan: 62000, stok: 40, kategori: 'sayur', penjual: 'Pak Darman');

Map<String, dynamic> masuk({List<Map<String, dynamic>>? daftar}) => {
  'data': [
    {
      'produk': rawit,
      'stok_bebas': 40,
      'diminta': 65,
      'daftar': daftar ?? [tawaran(1, 'Warung Apip', 10, 54000), tawaran(2, 'Kantin Polibatam', 25, 47000), tawaran(3, 'Resto Seafood Barelang', 30, 50000)],
    },
  ],
};

Map<String, dynamic> run(String status, {bool tanya = false, Map<String, dynamic>? jawaban}) => {
  'data': {
    'id': 'r1',
    'status': status,
    'masukan': 'Nilai semua penawaran',
    'langkah': [
      {'id': 1, 'tool': 'baca_penawaran', 'judul': 'Membaca penawaran', 'ringkasan': '3 penawaran, 65 kg', 'status': 'perhatian'},
    ],
    'riwayat': <Object>[],
    'pertanyaan': [
      if (tanya)
        {
          'teks': 'Stok tidak cukup. Siapa yang didahulukan?',
          'pilihan': ['Harga tertinggi', 'Pembeli rutin'],
        },
    ],
    'alasan_gagal': null,
    'produk_id': 9,
    'draf': null,
    'jawaban': jawaban,
  },
};

Map<String, dynamic> rekomendasi({String ketiga = 'balik', int hasil = 2130000}) => {
  'id': 'a1',
  'stok': 40,
  'terpakai': ketiga == 'balik' ? 40 : 10,
  'sisa': ketiga == 'balik' ? 0 : 30,
  'hasil': hasil,
  'item': [
    {'penawaran_id': 1, 'keputusan': 'terima', 'harga_balik': null, 'alasan': 'Masih wajar'},
    {'penawaran_id': 2, 'keputusan': 'tolak', 'harga_balik': null, 'alasan': 'Sisa stok tidak cukup'},
    {'penawaran_id': 3, 'keputusan': ketiga, 'harga_balik': ketiga == 'balik' ? 53000 : null, 'alasan': 'Terlalu rendah'},
  ],
};

Map<String, dynamic> kiriman({String status = 'menunggu'}) => {
  'id': 5,
  'kode': 'JLA-2812-0001',
  'status': status,
  'selesai': false,
  'pembeli': 'Warung Bu Sari',
  'kirim': 'Jumat 1 Jan, 07.00 sampai 09.00',
  'alamat': 'Jl. Contoh 1, Batam',
  'dibayar_pada': '28 Des, 10.00',
  'dikirim_pada': status == 'menunggu' ? null : '28 Des, 11.00',
  'tiba_pada': status == 'tiba' ? '28 Des, 11.40' : null,
  'item': [
    {'nama': 'Cabai Rawit', 'jumlah': 5, 'satuan': 'kg', 'subtotal': 280000, 'kategori': 'sayur', 'foto': null},
  ],
  'total': 280000,
};

Map<String, dynamic> beranda({bool kosong = false}) => {
  'nama': 'Pak Darman',
  'pemberitahuan': kosong
      ? <Object>[]
      : [
          {'judul': 'Periksa harga cabai', 'isi': 'Harganya jauh di atas acuan.'},
        ],
  'penawaran': kosong ? null : {'nama': 'Cabai Rawit', 'satuan': 'kg', 'banyak': 3, 'diminta': 65, 'stok_bebas': 40},
  'kirim': kosong ? <Object>[] : [kiriman()],
  'produk': kosong ? <Object>[] : [rawit],
  'uang': {'cair': 1840000, 'ditahan': 486000},
};

void main() {
  late ServerUji server;

  setUp(() {
    server = ServerUji();
    server.rute.addAll({
      '/saya': (_) => (200, {'user': akun('petani')['user']}),
      '/penjual/beranda': (_) => (200, beranda()),
      '/penjual/produk': (_) => (
        200,
        {
          'data': [rawit],
        },
      ),
      '/penjual/penawaran': (_) => (200, masuk()),
      '/penjual/pengiriman': (_) => (
        200,
        {
          'data': [kiriman()],
        },
      ),
      '/penjual/pengiriman/5': (_) => (200, {'data': kiriman()}),
    });
  });

  List<Map<String, dynamic>> ke(String jalur) => [
    for (final m in server.masuk)
      if (m.$1 == jalur) m.$2,
  ];

  Future<void> buka(WidgetTester t, [String peran = 'petani']) => bukaAplikasi(t, server, PenyimpananUji({'token': 'x', 'peran': peran}));

  Future<void> gulirKe(WidgetTester t, Finder cari) async {
    await t.scrollUntilVisible(cari, 200, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
  }

  Future<void> sampaiRekomendasi(WidgetTester t) async {
    server.rute['/penjual/penawaran/nilai'] = (_) => (201, run('butuh_jawaban', tanya: true));
    server.rute['/agent/runs/r1/jawab'] = (_) => (200, run('menunggu_persetujuan', jawaban: rekomendasi()));
    await buka(t);
    await ketuk(t, 'Putuskan');
    await ketuk(t, 'Minta agen menilai');
    await t.tap(find.text('Kirim jawaban ke agen'));
    await t.pumpAndSettle();
    expect(ke('/agent/runs/r1/jawab'), isEmpty, reason: 'belum memilih prioritas');
    await ketuk(t, 'Harga tertinggi');
    await ketuk(t, 'Kirim jawaban ke agen');
  }

  test('membaca angka yang diketik', () {
    expect(
      [
        for (final s in ['25,5', '25.5', '1.000', ' 40 ', 'abc', '']) bacaAngka(s),
      ],
      [25.5, 25.5, 1000, 40, null, null],
    );
  });

  testWidgets('beranda penjual menampilkan penawaran, kiriman, stok, dan uang', (t) async {
    await buka(t);
    expect(find.textContaining('Pak Darman'), findsOneWidget);
    expect(find.text('3 penawaran cabai rawit'), findsOneWidget);
    expect(find.text('Permintaan 65 kg, stokmu 40 kg'), findsOneWidget);
    expect(t.getSize(find.descendant(of: find.byType(BilahStok), matching: find.byType(ColoredBox)).last).height, 12);
    expect(find.text('Warung Bu Sari'), findsOneWidget);
    await gulirKe(t, find.text('Rp1.840.000'));
    expect(find.textContaining('Rp486.000 lagi masih ditahan'), findsOneWidget);
    await ketuk(t, 'Buat listing');
    expect(find.text('Foto hasil panen'), findsOneWidget);
  });

  testWidgets('beranda kosong dan gagal dimuat', (t) async {
    server.rute['/penjual/beranda'] = (_) => (500, {});
    await buka(t, 'koperasi');
    expect(find.text('Belum bisa dimuat'), findsOneWidget);
    server.rute['/penjual/beranda'] = (_) => (200, beranda(kosong: true));
    await ketuk(t, 'Coba lagi');
    expect(find.text('Semua penawaran sudah dijawab.'), findsOneWidget);
    expect(find.text('Tidak ada yang perlu diantar.'), findsOneWidget);
  });

  testWidgets('agen bertanya prioritas, lalu jawaban terkirim hanya setelah disetujui', (t) async {
    await sampaiRekomendasi(t);
    expect(ke('/penjual/penawaran/nilai').single, {'produk_id': 9});
    expect(ke('/agent/runs/r1/jawab').single, {'jawaban': 'Harga tertinggi'});
    expect(find.text('40 dari 40 kg terpakai'), findsOneWidget);
    expect(find.text('Rp53.000'), findsOneWidget);
    await ketuk(t, 'Agen sudah menjalankan 1 pemeriksaan');
    expect(find.text('baca_penawaran()'), findsOneWidget);
    await gulirKe(t, find.text('Rp2.130.000'));
    await gulirKe(t, find.text('Mengirim jawaban sebelum kamu setuju'));
    expect(ke('/approvals/a1/setujui'), isEmpty);

    server.rute['/approvals/a1/setujui'] = (_) => (200, run('disetujui', jawaban: rekomendasi()));
    server.rute['/penjual/penawaran'] = (_) => (
      200,
      masuk(
        daftar: [
          tawaran(1, 'Warung Apip', 10, 54000, status: 'sepakat'),
          tawaran(2, 'Kantin Polibatam', 25, 47000, status: 'tolak'),
          tawaran(3, 'Resto Seafood Barelang', 30, 50000, status: 'balik', balik: 53000),
        ],
      ),
    );
    await ketuk(t, 'Setujui dan kirim jawaban');
    expect(ke('/approvals/a1/setujui').single, {'total': 2130000});
    await t.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await t.pumpAndSettle();
    expect(find.text('Jawabanmu'), findsOneWidget);
    expect(find.text('Sepakat Rp54.000'), findsOneWidget);
    expect(find.text('Ditawar Rp53.000'), findsOneWidget);
    expect(find.text('Setujui dan kirim jawaban'), findsNothing);
  });

  testWidgets('penjual mengubah satu rekomendasi sebelum menyetujui', (t) async {
    await sampaiRekomendasi(t);
    server.rute['/penjual/approvals/a1/jawaban'] = (_) => (200, run('menunggu_persetujuan', jawaban: rekomendasi(ketiga: 'tolak', hasil: 540000)));
    await gulirKe(t, find.text('Resto Seafood Barelang'));
    await ketuk(t, 'Resto Seafood Barelang');
    expect(find.text('Rp1.590.000'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Tambah harga tawar balik'));
    await t.pumpAndSettle();
    expect(find.text('Rp53.500'), findsOneWidget);
    await ketuk(t, 'Tolak');
    await ketuk(t, 'Simpan ke rekomendasi');
    expect(ke('/penjual/approvals/a1/jawaban').single, {'penawaran_id': 3, 'keputusan': 'tolak', 'harga_balik': null});
    await t.pump(const Duration(seconds: 3));
    await gulirKe(t, find.text('Rp540.000'));
    expect(ke('/approvals/a1/setujui'), isEmpty);
  });

  testWidgets('stok berubah: penolakan server tampil dan bisa dinilai ulang', (t) async {
    await sampaiRekomendasi(t);
    server.rute['/approvals/a1/setujui'] = (_) => (409, {'message': 'Stok tinggal 35 kg.', ...run('menunggu_persetujuan', jawaban: rekomendasi())});
    await ketuk(t, 'Setujui dan kirim jawaban');
    await gulirKe(t, find.text('Stok tinggal 35 kg.'));
    await ketuk(t, 'Nilai ulang');
    expect(ke('/penjual/penawaran/nilai'), hasLength(2));
  });

  testWidgets('menjawab satu penawaran tanpa agen', (t) async {
    server.rute['/penjual/penawaran/1/jawab'] = (_) => (200, masuk());
    await buka(t);
    await ketuk(t, 'Putuskan');
    await ketuk(t, 'Warung Apip');
    expect(find.text('9 kali belanja, rating 4,7'), findsOneWidget);
    await ketuk(t, 'Tawar balik');
    expect(find.text('Rp55.000'), findsOneWidget);
    await ketuk(t, 'Kirim jawaban ini');
    expect(ke('/penjual/penawaran/1/jawab').single, {'keputusan': 'balik', 'harga_balik': 55000});
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('ubah stok, tandai habis, dan stok yang sudah berubah', (t) async {
    const jalur = '/penjual/produk/9/stok';
    server.rute[jalur] = (_) => (200, {'data': rawit});
    await buka(t);
    await ketuk(t, 'Produk');
    await ketuk(t, 'Cabai Rawit');
    await t.enterText(find.byType(TextField), 'banyak');
    await ketuk(t, 'Simpan stok');
    expect(find.text('Isi angka 0 sampai 99.999'), findsOneWidget);
    await t.enterText(find.byType(TextField), '25,5');
    await ketuk(t, 'Simpan stok');
    await t.pump(const Duration(seconds: 3));
    await ketuk(t, 'Cabai Rawit');
    await ketuk(t, 'Tandai habis');
    expect(ke(jalur), [
      {'stok': 25.5, 'dari': 40.0},
      {'stok': 0.0, 'dari': 40.0},
    ]);
    await t.pump(const Duration(seconds: 3));

    server.rute[jalur] = (_) => (409, {'message': 'Stok berubah karena ada pesanan masuk.'});
    await ketuk(t, 'Cabai Rawit');
    await ketuk(t, 'Simpan stok');
    expect(find.text('Stok berubah karena ada pesanan masuk.'), findsOneWidget);
    expect(find.text('Simpan stok'), findsNothing);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('penjual berangkat mengantar lalu menandai sampai', (t) async {
    await buka(t);
    await ketuk(t, 'Pesanan');
    await ketuk(t, 'Warung Bu Sari');
    expect(find.text('Jl. Contoh 1, Batam'), findsOneWidget);
    String status = 'menunggu';
    (int, Map<String, dynamic>) ubah(String baru) {
      status = baru;
      server.rute['/penjual/pengiriman/5'] = (_) => (200, {'data': kiriman(status: status)});
      return (200, {'data': kiriman(status: status)});
    }

    server.rute['/penjual/pengiriman/5/kirim'] = (_) => ubah('dikirim');
    server.rute['/penjual/pengiriman/5/tiba'] = (_) => ubah('tiba');

    await ketuk(t, 'Berangkat antar');
    expect(ke('/penjual/pengiriman/5/kirim'), hasLength(1));
    expect(find.text('Berangkat 28 Des, 11.00'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));

    await ketuk(t, 'Sudah sampai');
    expect(ke('/penjual/pengiriman/5/tiba'), isEmpty, reason: 'ditanya dulu');
    await ketuk(t, 'Ya, sudah sampai');
    expect(ke('/penjual/pengiriman/5/tiba'), hasLength(1));
    expect(find.text('Sampai 28 Des, 11.40'), findsOneWidget);
    expect(find.text('Sudah sampai'), findsNothing);
    expect(find.text('Berangkat antar'), findsNothing);
  });

  testWidgets('daftar kosong punya keterangan', (t) async {
    server.rute['/penjual/pengiriman'] = (_) => (200, {'data': []});
    server.rute['/penjual/penawaran'] = (_) => (200, {'data': []});
    await buka(t);
    await ketuk(t, 'Pesanan');
    expect(find.text('Tidak ada yang perlu diantar'), findsOneWidget);
    await ketuk(t, 'Sudah sampai');
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text('Belum ada yang sampai'), findsOneWidget);
    await ketuk(t, 'Penawaran');
    expect(find.text('Belum ada penawaran'), findsOneWidget);
    expect(find.text('Minta agen menilai'), findsNothing);
  });

  testWidgets('huruf 1,3 kali tidak meluber di layar penjual', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await sampaiRekomendasi(t);
    await gulirKe(t, find.text('Resto Seafood Barelang'));
    await ketuk(t, 'Resto Seafood Barelang');
    await t.pageBack().catchError((_) {});
    expect(t.takeException(), isNull);
  });

  // ----- sisi pembeli -----

  testWidgets('pembeli mengajukan penawaran dari detail produk', (t) async {
    server.rute['/produk'] = (_) => (
      200,
      {
        'data': [rawit],
      },
    );
    server.rute['/produk/9'] = (_) => (200, {'data': rawit});
    await buka(t, 'pembeli');
    await gulirKe(t, find.text('Cabai Rawit').first);
    await t.tap(find.text('Cabai Rawit').first);
    await t.pumpAndSettle();
    await gulirKe(t, find.text('Ajukan penawaran'));
    await ketuk(t, 'Ajukan penawaran');
    final kolom = find.byType(TextField);
    await t.enterText(kolom.first, '41');
    await t.enterText(kolom.last, '20000');
    await ketuk(t, 'Kirim penawaran');
    expect(find.text('Minimal 10, paling banyak stok 40'), findsOneWidget);
    expect(find.text('Isi antara Rp33.600 dan Rp56.000'), findsOneWidget);
    await t.enterText(kolom.first, '12');
    await t.enterText(kolom.last, '53.000');
    server.rute['/penawaran'] = (_) => (201, {'data': []});
    await ketuk(t, 'Kirim penawaran');
    expect(ke('/penawaran').last, {'produk_id': 9, 'jumlah': 12.0, 'harga': 53000});
    expect(find.text('Penawaran terkirim ke Pak Darman'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('pembeli menerima tawar balik lalu melihat harga sepakat di keranjang', (t) async {
    Map<String, dynamic> punya(String status) => {
      'data': [
        {'id': 3, 'produk': rawit, 'jumlah': 30, 'harga': 50000, 'harga_balik': 53000, 'status': status},
      ],
    };
    server.rute['/penawaran'] = (_) => (200, punya('balik'));
    server.rute['/penawaran/3/terima'] = (_) {
      server.rute['/keranjang'] = (_) => (
        200,
        {
          'item': [
            {'produk': rawit, 'jumlah': 30, 'harga_sepakat': 53000, 'subtotal': 1590000, 'hemat': 270000, 'masalah': null},
          ],
          'subtotal': 1590000,
          'hemat': 270000,
        },
      );
      return (200, punya('sepakat'));
    };
    server.rute['/keranjang/9'] = (_) => (200, {'item': [], 'subtotal': 0, 'hemat': 0});
    await buka(t, 'pembeli');
    await ketuk(t, 'Pesanan');
    expect(find.text('Penawaranmu'), findsOneWidget);
    await ketuk(t, 'Terima Rp1.590.000');
    expect(find.text('Sepakat'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await ketuk(t, 'Buka keranjang');
    expect(find.text('Harga sepakat Rp53.000/kg'), findsOneWidget);
    expect(find.bySemanticsLabel('Tambah Cabai Rawit'), findsNothing);
    await ketuk(t, 'Hapus');
    expect(ke('/keranjang/9'), isEmpty);
    await ketuk(t, 'Hapus dari keranjang');
    expect(ke('/keranjang/9').single, {'jumlah': 0.0});
  });
}

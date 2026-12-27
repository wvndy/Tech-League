import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';
import 'pesanan_test.dart' show pesanan;

final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

const _usulan = [
  {
    'id': 'a:nonaktifkan_produk',
    'judul': 'Nonaktifkan produk',
    'keterangan': 'Produk hilang dari katalog',
    'alasan': 'Harga 139% di atas acuan.',
    'berisiko': true,
  },
  {
    'id': 'a:minta_perbaikan_harga',
    'judul': 'Minta penjual memperbaiki harga',
    'keterangan': 'Pesan tampil di toko',
    'alasan': 'Bisa salah ketik.',
    'berisiko': false,
  },
];

Map<String, dynamic> _kasus({bool sengketa = false, bool terbuka = true, String? arahan}) => {
  'id': 3,
  'jenis': sengketa ? 'sengketa' : 'harga',
  'judul': sengketa ? 'Laporan pembeli: rusak' : 'Harga cabai merah jauh di atas acuan',
  'ringkasan': sengketa ? 'JLA-1, dana ditahan' : 'Cabai Merah, Toko Segar Jaya',
  'tingkat': 'tinggi',
  'terbuka': terbuka,
  'arahan': arahan,
  'is_contoh': true,
  'produk': sengketa ? null : produkUji(9, 'Cabai Merah', harga: 122000, acuan: 51000, kategori: 'sayur'),
};

Map<String, dynamic> _run(String status) => {
  'id': 'r1',
  'status': status,
  'masukan': 'Periksa kasus ini.',
  'langkah': [
    {'id': 1, 'tool': 'baca_kasus', 'judul': 'Membaca kasus', 'ringkasan': '4 bukti', 'status': 'selesai'},
  ],
  'riwayat': <Object>[],
  'pertanyaan': <Object>[],
  'alasan_gagal': status == 'gagal' ? 'Layanan AI belum diaktifkan di server.' : null,
  'produk_id': null,
};

Map<String, dynamic> _detail(Map<String, dynamic> kasus, {String? run}) => {
  'data': {
    ...kasus,
    'bukti': [
      ['Akun penjual', 'Umur 2 hari, belum ada ulasan'],
    ],
    'foto': null,
    'dana': 414000,
    'run': run == null ? null : _run(run),
    'ketidakpastian': run == 'menunggu_persetujuan' ? 'Penjual bisa saja salah ketik.' : null,
    'usulan': run == 'menunggu_persetujuan' ? _usulan : <Object>[],
    'bisa_ditindak': run == 'menunggu_persetujuan' && kasus['terbuka'] == true,
  },
};

void main() {
  late ServerUji server;
  late PenyimpananUji simpan;
  late Map<String, dynamic> kasus;
  late int tindakan;

  setUp(() {
    server = ServerUji();
    simpan = PenyimpananUji({'token': 'x', 'peran': 'admin'});
    kasus = _kasus();
    tindakan = 0;
    server.rute['/admin/kasus'] = (_) => (
      200,
      {
        'baru': [if (kasus['terbuka'] == true) kasus],
        'diarahkan': [if (kasus['terbuka'] != true) kasus],
        'pemeriksaan': {'produk': 10, 'pesanan': 1, 'jam': '09.05'},
        'tindakan': tindakan,
        'platform': {'di_bawah_acuan': 90, 'dana_ditahan': 414000, 'bersengketa': 0, 'penjual_aktif': 5},
      },
    );
  });

  int banyak(String jalur) => server.masuk.where((m) => m.$1 == jalur).length;

  testWidgets('kasus diperiksa agen lalu tindakannya dijalankan setelah konfirmasi', (t) async {
    String? run;
    server.rute['/admin/kasus/3'] = (_) {
      if (run == 'berjalan') run = 'menunggu_persetujuan';
      return (200, _detail(kasus, run: run));
    };
    server.rute['/admin/kasus/3/periksa'] = (_) => (201, _detail(kasus, run: run = 'berjalan'));
    server.rute['/admin/kasus/3/arahan'] = (_) {
      kasus = _kasus(terbuka: false, arahan: 'Menunggu persetujuan tindakan');
      tindakan = 2;
      return (200, _detail(kasus, run: run));
    };
    server.rute['/admin/tindakan'] = (_) => (
      200,
      {
        'data': [
          if (tindakan > 0) {'kasus': kasus, 'tindakan': _usulan},
        ],
      },
    );
    server.rute['/admin/tindakan/jalankan'] = (_) {
      tindakan = 0;
      return (200, {'data': <Object>[]});
    };

    await bukaAplikasi(t, server, simpan);
    expect(find.text('1 kasus menunggu'), findsOneWidget);
    expect(find.textContaining('10 produk dan 1 pesanan'), findsOneWidget);

    await t.tap(find.text('Harga cabai merah jauh di atas acuan'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Agen mengumpulkan bukti'), findsOneWidget);
    await ketuk(t, 'Tindak lanjuti');
    expect(banyak('/admin/kasus/3/arahan'), 0, reason: 'belum bisa ditindak selama agen bekerja');

    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.textContaining('Penjual bisa saja salah ketik.'), findsOneWidget);
    expect(find.text('139% di atas acuan'), findsOneWidget);
    expect(find.textContaining('Data contoh'), findsOneWidget);
    expect(banyak('/admin/kasus/3/periksa'), 1);

    await ketuk(t, 'Tindak lanjuti');
    await t.pump(const Duration(seconds: 4));
    await t.tap(find.bySemanticsLabel('Kembali'));
    await t.pumpAndSettle();
    expect(find.text('Belum ada yang dijalankan'), findsOneWidget);
    await ketuk(t, 'Periksa');
    expect(find.text('Periksa 2 tindakan'), findsOneWidget);

    await ketuk(t, 'Konfirmasi 1 tindakan berisiko');
    expect(banyak('/admin/tindakan/jalankan'), 0);
    await ketuk(t, 'Izinkan');
    expect(find.text('Risiko sudah dikonfirmasi'), findsOneWidget);
    await ketuk(t, 'Jalankan 2 tindakan');
    final kirim = server.masuk.lastWhere((m) => m.$1 == '/admin/tindakan/jalankan').$2;
    expect(kirim['pilih'], ['a:nonaktifkan_produk', 'a:minta_perbaikan_harga']);
    expect(kirim['konfirmasi'], ['a:nonaktifkan_produk']);
    expect(find.text('Tindakan selesai'), findsOneWidget);
  });

  testWidgets('menolak risiko melepas centangnya', (t) async {
    tindakan = 2;
    server.rute['/admin/tindakan'] = (_) => (
      200,
      {
        'data': [
          {'kasus': kasus, 'tindakan': _usulan},
        ],
      },
    );
    server.rute['/admin/tindakan/jalankan'] = (_) => (409, {'message': 'Sebagian tindakan sudah tidak berlaku.'});
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Periksa');
    await ketuk(t, 'Konfirmasi 1 tindakan berisiko');
    await ketuk(t, 'Jangan jalankan');
    await ketuk(t, 'Jalankan 1 tindakan');
    final kirim = server.masuk.lastWhere((m) => m.$1 == '/admin/tindakan/jalankan').$2;
    expect(kirim['pilih'], ['a:minta_perbaikan_harga']);
    expect(kirim['konfirmasi'], isEmpty);
    expect(find.text('Tindakan selesai'), findsNothing);
    expect(find.text('Sebagian tindakan sudah tidak berlaku.'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('sengketa diputuskan lewat lembar konfirmasi, juga saat agen gagal', (t) async {
    kasus = _kasus(sengketa: true);
    server.rute['/admin/kasus/3'] = (_) => (200, _detail(kasus, run: 'gagal'));
    server.rute['/admin/kasus/3/putus'] = (_) {
      kasus = _kasus(sengketa: true, terbuka: false, arahan: 'Dana dikembalikan ke pembeli');
      return (200, _detail(kasus, run: 'gagal'));
    };
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Laporan pembeli: rusak');
    expect(find.text('Layanan AI belum diaktifkan di server.'), findsOneWidget);
    expect(find.text('Periksa lagi'), findsOneWidget);

    await ketuk(t, 'Kembalikan dana');
    expect(find.textContaining('Rp414.000 (simulasi) kembali ke pembeli'), findsOneWidget);
    await ketuk(t, 'Batal');
    expect(banyak('/admin/kasus/3/putus'), 0);
    await ketuk(t, 'Kembalikan dana');
    await ketuk(t, 'Ya, kembalikan dana');
    expect(server.masuk.lastWhere((m) => m.$1 == '/admin/kasus/3/putus').$2, {'putusan': 'refund', 'total': 414000, 'konfirmasi': true});
    expect(find.text('Dana dikembalikan ke pembeli.'), findsOneWidget);
    expect(find.text('Kembalikan dana'), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('audit log dari profil bisa disaring', (t) async {
    server.rute['/saya'] = (_) => (200, akun('admin'));
    server.rute['/admin/audit'] = (isi) => (
      200,
      {
        'tanggal': 'Senin 28 Desember',
        'data': [
          if (isi['pelaku'] != 'admin') {'id': 1, 'teks': 'Agen mengusulkan tindakan', 'pelaku': 'Agen', 'jam': '09.10'},
        ],
      },
    );
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'Profil');
    await ketuk(t, 'Audit log');
    expect(find.text('Hari ini, Senin 28 Desember'), findsOneWidget);
    expect(find.text('Agen, 09.10'), findsOneWidget);
    await ketuk(t, 'Admin');
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpAndSettle();
    expect(find.text('Belum ada catatan'), findsOneWidget);
  });

  testWidgets('pembeli melaporkan masalah dengan foto, lalu menunggu admin', (t) async {
    var dilaporkan = false;
    simpan = PenyimpananUji({'token': 'x', 'peran': 'pembeli'});
    Map<String, dynamic> isi() => pesanan('tiba', dilaporkan: dilaporkan);
    server.rute['/pesanan'] = (_) => (
      200,
      {
        'data': [isi()],
      },
    );
    server.rute['/pesanan/7'] = (_) => (200, {'data': isi()});
    server.rute['/pesanan/7/lapor'] = (_) {
      dilaporkan = true;
      return (200, {'data': isi()});
    };
    await bukaAplikasi(t, server, simpan, foto: _png);
    await ketuk(t, 'Pesanan');
    await ketuk(t, 'Laporkan');
    expect(find.text('Jelaskan masalahnya dulu'), findsOneWidget);
    await ketuk(t, 'Rusak');
    await t.enterText(find.byType(TextField), 'Telurnya pecah sepuluh butir');
    await t.pumpAndSettle();
    await ketuk(t, 'Foto bukti');
    await ketuk(t, 'Kirim laporan');
    final kirim = server.masuk.lastWhere((m) => m.$1 == '/pesanan/7/lapor').$2;
    expect(kirim['alasan'], 'Rusak');
    expect(kirim['foto'], greaterThan(0));
    expect(find.text('Laporan ditinjau'), findsOneWidget);
    expect(find.text('Periksa dan konfirmasi'), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });
}

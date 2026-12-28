import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

Future<void> _gulirKe(WidgetTester t, String teks) async {
  await t.scrollUntilVisible(find.text(teks), 200, scrollable: find.byType(Scrollable).first);
  await ketuk(t, teks);
}

void main() {
  testWidgets('admin melihat transaksi, harga acuan, dan laporan dari server', (t) async {
    final server = ServerUji();
    server.rute['/saya'] = (_) => (200, {'user': akun('admin')['user']});
    server.rute['/admin/kasus'] = (_) => (200, {'data': [], 'diarahkan': [], 'tindakan': 0, 'ringkas': {}});
    server.rute['/admin/transaksi'] = (_) => (
      200,
      {
        'ditahan': 56000,
        'menunggu': 1,
        'cair_minggu': 112000,
        'dikembalikan': 0,
        'terbaru': [
          {'id': 1, 'kode': 'JLA-B', 'keterangan': 'Budi, hari ini', 'total': 56000, 'status': 'Ditahan', 'kasus_id': null},
        ],
      },
    );
    server.rute['/admin/harga'] = (_) => (200, {'sumber': 'Panel Harga Badan Pangan Nasional', 'tanggal': null, 'data': []});
    server.rute['/admin/harga/perbarui'] = (_) => (424, {'message': 'Panel Harga tidak bisa dihubungi. Harga lama tetap dipakai.'});
    server.rute['/admin/laporan'] = (_) => (
      200,
      {
        'bulan': 'Desember',
        'bulan_lalu': 'November',
        'total': 112000,
        'lalu': 56000,
        'bulanan': [
          {'label': 'Nov', 'nilai': 56000},
          {'label': 'Des', 'nilai': 112000},
        ],
        'penjual_aktif': 3,
        'dihemat': 12000,
        'di_bawah_acuan': 9.7,
        'sengketa': null,
        'csv': 'Laporan,Desember 2026',
      },
    );
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-admin', 'peran': 'admin'}));

    await ketuk(t, 'Transaksi');
    expect(find.text('JLA-B'), findsOneWidget);
    expect(find.text('Ditahan'), findsOneWidget);

    await ketuk(t, 'Profil');
    await _gulirKe(t, 'Harga acuan');
    expect(find.text('Belum ada harga'), findsOneWidget);
    await ketuk(t, 'Perbarui sekarang');
    expect(find.text('Panel Harga tidak bisa dihubungi. Harga lama tetap dipakai.'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));

    await t.tap(find.bySemanticsLabel('Kembali'));
    await t.pumpAndSettle();
    await _gulirKe(t, 'Laporan bulanan');
    expect(find.text('Laporan Desember'), findsWidgets);
    expect(find.text('Rp112.000'), findsOneWidget);
    expect(find.text('Salin laporan (CSV)'), findsOneWidget);
  });

  testWidgets('tiap harga acuan menyebut wilayah angkanya', (t) async {
    final server = ServerUji();
    server.rute['/saya'] = (_) => (200, {'user': akun('admin')['user']});
    server.rute['/admin/kasus'] = (_) => (200, {'data': [], 'diarahkan': [], 'tindakan': 0, 'ringkas': {}});
    server.rute['/admin/harga'] = (_) => (
      200,
      {
        'sumber': 'Panel Harga Badan Pangan Nasional',
        'tanggal': '28 Des 2026',
        'data': [
          {'komoditas': 'Cabai Rawit', 'harga': 88000, 'satuan': 'kg', 'tanggal': '28 Des', 'wilayah': 'Kepulauan Riau'},
          {'komoditas': 'Cabai Merah Besar', 'harga': 51000, 'satuan': 'kg', 'tanggal': '27 Des', 'wilayah': 'rata-rata nasional'},
        ],
      },
    );
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'token-admin', 'peran': 'admin'}));

    await ketuk(t, 'Profil');
    await _gulirKe(t, 'Harga acuan');
    expect(find.text('Kepulauan Riau'), findsOneWidget);
    expect(find.text('Rata-rata nasional, per 27 Des'), findsOneWidget);
  });
}

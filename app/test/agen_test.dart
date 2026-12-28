import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/komponen/garis_acuan.dart';

import 'alat_uji.dart';

Map<String, dynamic> langkah(int id, String tool, String judul, String? ringkasan, [String status = 'selesai']) => {
  'id': id,
  'tool': tool,
  'judul': judul,
  'ringkasan': ringkasan,
  'status': status,
};

Map<String, dynamic> run(String status, {Map<String, dynamic> isi = const {}}) => {
  'data': {
    'id': 'r1',
    'status': status,
    'masukan': 'kakap 20 kg jumat',
    'langkah': <Object>[],
    'riwayat': <Object>[],
    'pertanyaan': <Object>[],
    'alasan_gagal': null,
    'draf': null,
    ...isi,
  },
};

Map<String, dynamic> draf({int total = 1614000, Map<String, dynamic>? pesanan}) => {
  'id': 'a1',
  'status': 'menunggu',
  'waktu': 'Jumat 1 Jan, 07.00 sampai 09.00',
  'kurir': {'nama': 'Kurir pendingin JALA', 'keterangan': 'Diantar terpisah per penjual'},
  'item': [
    {'produk': produkUji(1, 'Kakap Merah', harga: 78000, acuan: 85000, stok: 12), 'jumlah': 12, 'harga': 78000, 'subtotal': 936000},
    {'produk': produkUji(2, 'Kakap Merah', harga: 80000, acuan: 85000, penjual: 'Pak Samsul'), 'jumlah': 8, 'harga': 80000, 'subtotal': 640000},
  ],
  'subtotal': 1576000,
  'ongkir': 24000,
  'biaya_layanan': 2000,
  'hemat': 124000,
  'total': total,
  'pilihan_waktu': ['Kamis 31 Des, 15.00 sampai 17.00', 'Jumat 1 Jan, 07.00 sampai 09.00'],
  'pesanan': pesanan,
};

const tanyaPecah = {
  'teks': 'Mau dari dua penjual?',
  'pilihan': ['Ya, dari dua penjual', 'Cukup 12 kg'],
};

void main() {
  late ServerUji server;
  late PenyimpananUji simpan;

  setUp(() {
    server = ServerUji();
    simpan = PenyimpananUji({'token': 'x', 'peran': 'pembeli'});
  });

  List<(String, Map<String, dynamic>, String?)> ke(String jalur) => server.masuk.where((m) => m.$1 == jalur).toList();

  /// Untuk layar yang terus berputar, jadi tidak bisa memakai pumpAndSettle.
  Future<void> tunggu(WidgetTester t, [int ms = 100]) async {
    for (var i = 0; i < ms; i += 50) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tulis(WidgetTester t, String teks) async {
    await t.enterText(find.byType(TextField), teks);
    await t.pump();
    await t.tap(find.bySemanticsLabel('Kirim'));
    await tunggu(t);
  }

  Future<void> buka(WidgetTester t) async {
    await bukaAplikasi(t, server, simpan);
    await ketuk(t, 'AI');
  }

  Future<void> sampaiDraf(WidgetTester t) async {
    server.rute['/agent/runs'] = (_) => (201, run('menunggu_persetujuan', isi: {'draf': draf()}));
    await buka(t);
    await tulis(t, 'kakap 20 kg jumat');
    await t.pumpAndSettle();
    await ketuk(t, 'Periksa draf');
  }

  testWidgets('langkah agen dipantau tiap detik lalu pertanyaan dijawab', (t) async {
    final cari = langkah(1, 'cari_produk', 'Mencari di katalog', 'kakap: 2 produk dari 2 penjual');
    final stok = langkah(2, 'cek_stok', 'Memeriksa stok', 'H. Bahar 12 kg, Pak Samsul 14 kg', 'perhatian');
    var hasil = run('berjalan');
    server.rute['/agent/runs'] = (_) => (201, run('berjalan'));
    server.rute['/agent/runs/r1'] = (_) => (200, hasil);
    server.rute['/agent/runs/r1/jawab'] = (_) => (
      200,
      run(
        'menunggu_persetujuan',
        isi: {
          'langkah': [cari, stok, langkah(4, 'usulkan_pesanan', 'Menyusun draf', '2 barang, menunggu persetujuanmu')],
          'riwayat': [
            {'teks': 'Mau dari dua penjual?', 'jawaban': 'Ya, dari dua penjual', 'setelah': 2},
          ],
          'draf': draf(),
        },
      ),
    );

    await bukaAplikasi(t, server, simpan);
    await t.tap(find.text('Tulis'));
    await t.pumpAndSettle();
    await tulis(t, 'kakap 20 kg jumat');
    expect(find.text('Agen sedang berpikir'), findsOneWidget);
    expect(ke('/agent/runs').single.$2, {'masukan': 'kakap 20 kg jumat'});

    hasil = run(
      'berjalan',
      isi: {
        'langkah': [cari],
      },
    );
    await tunggu(t, 1100);
    expect(find.text('kakap: 2 produk dari 2 penjual'), findsOneWidget);
    expect(find.text('cari_produk()'), findsOneWidget);

    hasil = run(
      'butuh_jawaban',
      isi: {
        'langkah': [cari, stok],
        'pertanyaan': [tanyaPecah],
      },
    );
    await tunggu(t, 1100);
    await t.pumpAndSettle();
    expect(find.text('Mau dari dua penjual?'), findsOneWidget);
    final pantauan = ke('/agent/runs/r1').length;
    await t.pump(const Duration(seconds: 5));
    expect(ke('/agent/runs/r1').length, pantauan, reason: 'berhenti memantau saat menunggu pengguna');

    await ketuk(t, 'Ya, dari dua penjual');
    expect(ke('/agent/runs/r1/jawab').single.$2, {'jawaban': 'Ya, dari dua penjual'});
    expect(find.text('Draf siap diperiksa'), findsOneWidget);
    // Percakapan tampil di antara langkah sebelum dan sesudahnya.
    final y = [
      for (final s in ['cek_stok()', 'Mau dari dua penjual?', 'usulkan_pesanan()']) t.getTopLeft(find.text(s, skipOffstage: false)).dy,
    ];
    expect(y, [...y]..sort());
  });

  testWidgets('draf hanya menjadi pesanan setelah disetujui', (t) async {
    await sampaiDraf(t);
    expect(find.text('Kirim Jumat 1 Jan, 07.00 sampai 09.00.'), findsOneWidget);
    expect(find.text('Rp936.000'), findsOneWidget);
    expect(server.masuk.any((m) => m.$1.startsWith('/approvals')), isFalse);
    await t.scrollUntilVisible(find.text('Agen tidak akan'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Data contoh'), findsOneWidget);

    server.rute['/approvals/a1/setujui'] = (_) => (
      200,
      run(
        'disetujui',
        isi: {
          'draf': draf(pesanan: {'id': 7, 'kode': 'JLA-2712-ABC', 'status': 'menunggu_pembayaran', 'bayar_sebelum': '10.30'}),
        },
      ),
    );
    await ketuk(t, 'Setujui draf');
    expect(ke('/approvals/a1/setujui').single.$2, {'total': 1614000});
    expect(find.text('Pesanan JLA-2712-ABC dibuat'), findsOneWidget);
  });

  testWidgets('harga berubah menampilkan draf baru dan meminta persetujuan lagi', (t) async {
    await sampaiDraf(t);
    server.rute['/approvals/a1/setujui'] = (_) => (
      409,
      {
        'message': 'Harga berubah sejak draf dibuat.',
        ...run('menunggu_persetujuan', isi: {'draf': draf(total: 1700000)}),
      },
    );
    await ketuk(t, 'Setujui draf');
    expect(find.text('Harga berubah sejak draf dibuat.'), findsOneWidget);
    await ketuk(t, 'Setujui draf');
    expect(ke('/approvals/a1/setujui').last.$2, {'total': 1700000});
  });

  testWidgets('mengubah draf meneruskan percakapan, menolak tidak membuat pesanan', (t) async {
    await sampaiDraf(t);
    await ketuk(t, 'Ubah');
    await ketuk(t, 'Perbarui draf');
    expect(ke('/agent/runs').length, 1, reason: 'tidak ada yang diubah');
    await ketuk(t, 'Kamis 31 Des, 15.00 sampai 17.00');
    await ketuk(t, 'Perbarui draf');
    expect(ke('/agent/runs').last.$2, {'masukan': 'Kirim Kamis 31 Des, 15.00 sampai 17.00.', 'lanjutkan': 'r1'});
    expect(find.text('Draf siap diperiksa'), findsOneWidget);

    await ketuk(t, 'Periksa draf');
    server.rute['/approvals/a1/tolak'] = (_) => (200, run('ditolak'));
    await t.scrollUntilVisible(find.text('Tolak draf ini'), 200, scrollable: find.byType(Scrollable).first);
    await ketuk(t, 'Tolak draf ini');
    expect(find.textContaining('Tidak ada pesanan yang dibuat'), findsOneWidget);
  });

  testWidgets('beberapa pertanyaan dijawab di layar sesuaikan', (t) async {
    server.rute['/agent/runs'] = (_) => (
      201,
      run(
        'butuh_jawaban',
        isi: {
          'pertanyaan': [
            tanyaPecah,
            {
              'teks': 'Kapan dikirim?',
              'pilihan': ['Besok', 'Jumat'],
            },
          ],
        },
      ),
    );
    server.rute['/agent/runs/r1/jawab'] = (_) => (200, run('menunggu_persetujuan', isi: {'draf': draf()}));
    await buka(t);
    await tulis(t, 'kakap 20 kg');
    await t.pumpAndSettle();
    await ketuk(t, 'Jawab pertanyaan');
    await ketuk(t, 'Cukup 12 kg');
    await ketuk(t, 'Kirim jawaban');
    expect(ke('/agent/runs/r1/jawab'), isEmpty, reason: 'pertanyaan kedua belum dijawab');
    await ketuk(t, 'Jumat');
    await ketuk(t, 'Kirim jawaban');
    expect(ke('/agent/runs/r1/jawab').single.$2, {'jawaban': 'Mau dari dua penjual? Cukup 12 kg. Kapan dikirim? Jumat.'});
  });

  testWidgets('gagal menampilkan alasan dan bisa dicoba lagi', (t) async {
    server.rute['/agent/runs'] = (_) => (201, run('gagal', isi: {'alasan_gagal': 'Layanan AI belum diaktifkan di server.'}));
    await buka(t);
    await tulis(t, 'kakap 20 kg jumat');
    await t.pumpAndSettle();
    expect(find.text('Layanan AI belum diaktifkan di server.'), findsOneWidget);
    await ketuk(t, 'Coba lagi');
    expect(ke('/agent/runs').last.$2, {'masukan': 'kakap 20 kg jumat', 'lanjutkan': 'r1'});
  });

  testWidgets('koneksi putus tetap dipantau, dan tulisan yang ditolak tidak hilang', (t) async {
    server.rute['/agent/runs'] = (_) => (429, {'message': 'Agen masih mengerjakan permintaanmu sebelumnya.'});
    await buka(t);
    await tulis(t, 'telur 5 kg');
    await t.pumpAndSettle();
    expect(find.text('Agen masih mengerjakan permintaanmu sebelumnya.'), findsOneWidget);
    expect(find.text('telur 5 kg'), findsOneWidget);

    server.rute['/agent/runs'] = (_) => (201, run('berjalan'));
    server.rute['/agent/runs/r1'] = (_) => (200, run('menunggu_persetujuan', isi: {'draf': draf()}));
    await t.tap(find.bySemanticsLabel('Kirim'));
    await tunggu(t);
    server.mati = true;
    await tunggu(t, 1100);
    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);
    server.mati = false;
    await tunggu(t, 1100);
    await t.pumpAndSettle();
    expect(find.text('Draf siap diperiksa'), findsOneWidget);
  });

  testWidgets('daftar barang di chat memuat acuan dan membedakan harga resmi dari contoh', (t) async {
    server.rute['/agent/runs'] = (_) => (
      201,
      run(
        'butuh_jawaban',
        isi: {
          'temuan': [
            produkUji(1, 'Ikan Kembung', sumber: 'Panel Harga'),
            produkUji(2, 'Kakap Merah', harga: 78000, acuan: 85000),
            produkUji(3, 'Ikan Asin', acuan: null),
          ],
        },
      ),
    );
    await buka(t);
    await tulis(t, 'ada ikan apa');
    await t.pumpAndSettle();
    expect(find.byType(GarisAcuan, skipOffstage: false), findsNWidgets(2));
    expect(find.text('Belum ada harga acuan', skipOffstage: false), findsOneWidget);
    final sumber = find.textContaining('Tanda tegak pada garis', skipOffstage: false);
    expect(t.widget<Text>(sumber).data, contains('Ikan Kembung: Panel Harga, 27 Des 2026.\nKakap Merah: Data contoh, 27 Des 2026.'));
  });

  testWidgets('tab AI penjual membuka listing, bukan percakapan belanja', (t) async {
    server.rute['/saya'] = (_) => (200, {'user': akun('petani')['user']});
    await bukaAplikasi(t, server, PenyimpananUji({'token': 'x', 'peran': 'petani'}));
    await ketuk(t, 'AI');
    expect(find.text('Listing baru'), findsOneWidget);
    expect(find.text('JALA AI'), findsNothing);
  });
}

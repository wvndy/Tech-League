import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/inti/format.dart';
import 'package:jala/komponen/garis_acuan.dart';

import 'alat_uji.dart';

/// Server tiruan kecil yang menyimpan jumlah, seperti KeranjangController.
class TokoUji extends ServerUji {
  TokoUji(this.produk) {
    rute['/produk'] = (isi) => (
      200,
      {
        'data': [
          for (final p in produk)
            if ((isi['kategori'] == null || p['kategori'] == isi['kategori']) && '${p['nama']}'.toLowerCase().contains('${isi['cari'] ?? ''}')) p,
        ],
      },
    );
    rute['/keranjang'] = (_) => (200, _isi());
    for (final p in produk) {
      rute['/produk/${p['id']}'] = (_) => (200, {'data': p});
      rute['/keranjang/${p['id']}'] = (isi) {
        final j = (isi['jumlah'] as num).toDouble();
        if (j > (p['stok'] as double)) {
          return (
            422,
            {
              'message': 'x',
              'errors': {
                'jumlah': ['Stok tinggal ${angka(p['stok'] as double)} kg.'],
              },
            },
          );
        }
        j == 0 ? jumlah.remove(p['id']) : jumlah[p['id'] as int] = j;
        return (200, _isi());
      };
    }
  }

  final List<Map<String, dynamic>> produk;
  final Map<int, double> jumlah = {};

  Map<String, dynamic> _isi() {
    final item = [
      for (final e in jumlah.entries)
        {
          'produk': produk.firstWhere((p) => p['id'] == e.key),
          'jumlah': e.value,
          'subtotal': (e.value * (produk.firstWhere((p) => p['id'] == e.key)['harga'] as int)).round(),
          'hemat': 0,
          'masalah': null,
        },
    ];
    return {'item': item, 'subtotal': item.fold<int>(0, (a, i) => a + (i['subtotal']! as int)), 'hemat': 4000};
  }
}

void main() {
  late TokoUji toko;
  late PenyimpananUji simpan;

  setUp(() {
    toko = TokoUji([
      produkUji(1, 'Ikan Kembung'),
      produkUji(2, 'Kakap Merah', harga: 78000, acuan: 85000, stok: 2),
      produkUji(3, 'Cabai Rawit', harga: 70000, acuan: 62000, kategori: 'sayur', penjual: 'Pak Darman'),
    ]);
    simpan = PenyimpananUji({'token': 'x', 'peran': 'pembeli'});
  });

  test('format angka dan garis acuan sama dengan rancangan', () {
    expect([rupiah(500), rupiah(38000), rupiah(1240500), rupiah(-3040)], ['Rp500', 'Rp38.000', 'Rp1.240.500', '−Rp3.040']);
    expect([angka(2.0), angka(1.5)], ['2', '1,5']);
    expect(GarisAcuan.posisi(100, 100), 50);
    expect(GarisAcuan.posisi(1000, 100), 97);
    expect(GarisAcuan.banding(38000, 42000), '10% di bawah acuan');
    expect(GarisAcuan.banding(70000, 62000), '13% di atas acuan');
  });

  testWidgets('beranda hanya menaruh barang di bawah acuan di rak hemat', (t) async {
    await bukaAplikasi(t, toko, simpan);
    expect(find.text('Di bawah acuan hari ini'), findsOneWidget);
    // Dengan huruf kecil, rak "Baru mendarat" bisa ikut terlihat di layar pertama.
    expect(find.text('Ikan Kembung'), findsWidgets);
    expect(find.text('Cabai Rawit'), findsNothing);
    await t.scrollUntilVisible(find.text('Baru mendarat'), 200, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    expect(find.text('Ikan Kembung'), findsNWidgets(2));
    await t.scrollUntilVisible(find.textContaining('Data contoh'), 200, scrollable: find.byType(Scrollable).first);
  });

  testWidgets('beranda gagal dimuat bisa dicoba lagi', (t) async {
    toko.mati = true;
    await bukaAplikasi(t, toko, simpan);
    expect(find.text('Belum bisa dimuat'), findsOneWidget);
    toko.mati = false;
    await ketuk(t, 'Coba lagi');
    expect(find.text('Di bawah acuan hari ini'), findsOneWidget);
  });

  testWidgets('katalog bisa disaring, dicari, dan diurutkan', (t) async {
    await bukaAplikasi(t, toko, simpan);
    await ketuk(t, 'Katalog');
    await ketuk(t, 'Sayur');
    expect(find.text('Cabai Rawit'), findsOneWidget);
    expect(find.text('Ikan Kembung'), findsNothing);

    await t.enterText(find.byType(TextField), 'durian');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('Tidak ada “durian”'), findsOneWidget);
    await ketuk(t, 'Tampilkan semua');
    expect(find.text('Ikan Kembung'), findsOneWidget);

    await ketuk(t, 'Paling hemat dari acuan');
    await ketuk(t, 'Harga terendah');
    expect(toko.masuk.last.$2['urut'], 'murah');
  });

  testWidgets('ketukan cepat pada tambah berakhir di jumlah yang benar', (t) async {
    await bukaAplikasi(t, toko, simpan);
    await ketuk(t, 'Katalog');
    await t.tap(find.bySemanticsLabel('Tambah Ikan Kembung dari H. Bahar ke keranjang'));
    await t.pump();
    for (var i = 0; i < 3; i++) {
      await t.tap(find.bySemanticsLabel('Tambah Ikan Kembung'));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(toko.jumlah, {1: 4.0});
    expect(find.text('4 kg'), findsOneWidget);
  });

  testWidgets('penolakan stok dari server mengembalikan jumlah lama', (t) async {
    await bukaAplikasi(t, toko, simpan);
    await ketuk(t, 'Katalog');
    toko.produk[0]['stok'] = 0.0;
    await t.tap(find.bySemanticsLabel('Tambah Ikan Kembung dari H. Bahar ke keranjang'));
    await t.pumpAndSettle();
    expect(find.text('Stok tinggal 0 kg.'), findsOneWidget);
    expect(find.text('1 kg'), findsNothing);
    expect(toko.jumlah, isEmpty);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('detail menambah ke keranjang, lalu keranjang menampilkan total server', (t) async {
    await bukaAplikasi(t, toko, simpan);
    await ketuk(t, 'Katalog');
    await ketuk(t, 'Kakap Merah');
    expect(find.text('Hemat Rp7.000/kg'), findsOneWidget);
    expect(find.text('Acuan Rp85.000'), findsOneWidget);
    expect(find.textContaining('27 Des 2026'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('Tambah Kakap Merah'));
    await t.pumpAndSettle();
    // Stok hanya 2, jadi ketukan berikutnya tidak berpengaruh.
    await t.tap(find.bySemanticsLabel('Tambah Kakap Merah'));
    await t.pumpAndSettle();
    await ketuk(t, 'Tambah Rp156.000');
    expect(toko.jumlah, {2: 2.0});
    await t.pump(const Duration(seconds: 4));

    await t.tap(find.bySemanticsLabel('Keranjang, 1 barang'));
    await t.pumpAndSettle();
    expect(find.text('1 penjual, satu kali bayar.'), findsOneWidget);
    expect(find.text('Rp156.000'), findsNWidgets(2));
    expect(find.text('Checkout Rp156.000'), findsOneWidget);

    for (var i = 0; i < 2; i++) {
      await t.tap(find.bySemanticsLabel('Kurangi Kakap Merah'));
      await t.pumpAndSettle();
    }
    expect(find.text('Keranjang masih kosong'), findsOneWidget);
  });

  testWidgets('barang yang sudah tidak tersedia tidak bisa ditambah', (t) async {
    toko.produk[0]['tersedia'] = false;
    await bukaAplikasi(t, toko, simpan);
    await ketuk(t, 'Katalog');
    await ketuk(t, 'Ikan Kembung');
    await ketuk(t, 'Barang tidak tersedia');
    expect(toko.jumlah, isEmpty);
  });

  testWidgets('alamat: tambah dengan pemeriksaan, lalu jadikan utama', (t) async {
    final alamat = [
      {'id': 1, 'nama': 'Warung Apip', 'alamat': 'Jl. Ahmad Yani, Batam', 'patokan': null, 'utama': true},
    ];
    toko.rute['/alamat'] = (isi) {
      if (isi.isNotEmpty) alamat.add({'id': 2, ...isi, 'patokan': null, 'utama': false});
      return (200, {'alamat': alamat});
    };
    toko.rute['/alamat/2/utama'] = (_) {
      alamat[0]['utama'] = false;
      alamat[1]['utama'] = true;
      return (200, {'alamat': alamat});
    };
    await bukaAplikasi(t, toko, simpan);
    await ketuk(t, 'Warung Apip');
    await ketuk(t, 'Tambah alamat');
    await ketuk(t, 'Simpan alamat');
    expect(find.text('Isi nama tempat'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(0), 'Cabang');
    await t.enterText(find.byType(TextField).at(1), 'Jl. Contoh nomor 1');
    await ketuk(t, 'Simpan alamat');
    expect(find.text('Alamat tersimpan'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    await ketuk(t, 'Cabang');
    expect(alamat[1]['utama'], true);
    await t.pump(const Duration(seconds: 4));
  });
}

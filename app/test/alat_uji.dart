import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/inti/api.dart';
import 'package:jala/fitur/penjual/listing/bahan.dart';
import 'package:jala/fitur/pesanan/data.dart';
import 'package:jala/inti/penyimpanan.dart';
import 'package:jala/main.dart';

class PenyimpananUji implements Penyimpanan {
  PenyimpananUji([Map<String, String>? isi]) : isi = {...?isi};
  final Map<String, String> isi;

  @override
  Future<Map<String, String>> bacaSemua() async => isi;
  @override
  Future<void> tulis(String kunci, String nilai) async => isi[kunci] = nilai;
  @override
  Future<void> hapus(String kunci) async => isi.remove(kunci);
}

typedef Jawab = (int, Map<String, dynamic>);

/// Server tiruan. Hanya ada di folder tes.
class ServerUji implements HttpClientAdapter {
  /// Bawaan: etalase dan keranjang kosong, karena pembeli selalu mendarat di Beranda.
  final Map<String, Jawab Function(Map<String, dynamic>)> rute = {
    '/produk': (_) => (200, {'data': []}),
    '/keranjang': (_) => (200, {'item': [], 'subtotal': 0, 'hemat': 0}),
    '/alamat': (_) => (200, {'alamat': []}),
    '/pesanan': (_) => (200, {'data': []}),
    '/penawaran': (_) => (200, {'data': []}),
  };
  final List<(String, Map<String, dynamic>, String?)> masuk = [];
  bool mati = false;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? _, Future<void>? _) async {
    final isi = {
      ...o.queryParameters,
      ...switch (o.data) {
        final FormData f => {...Map.fromEntries(f.fields), for (final b in f.files) b.key: b.value.length},
        final Map m => m.cast<String, dynamic>(),
        _ => const <String, dynamic>{},
      },
    };
    masuk.add((o.path, isi, o.headers['Authorization'] as String?));
    if (mati) throw DioException.connectionError(requestOptions: o, reason: 'mati');
    final (kode, data) = rute[o.path]?.call(isi) ?? (404, {'message': 'Tidak ada ${o.path}'});
    return ResponseBody.fromString(
      jsonEncode(data),
      kode,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> akun([String peran = 'pembeli']) => {
  'token': 'token-$peran',
  'user': {'id': 1, 'nama': 'Warung Apip', 'email': '$peran@jala.test', 'no_hp': '081200000001', 'peran': peran, 'is_demo': true, 'terverifikasi': true},
};

const otp = {'verifikasi_id': 'id-otp', 'email': 'ra•••@jala.test'};

Future<void> bukaAplikasi(WidgetTester t, ServerUji server, PenyimpananUji simpan, {Uint8List? foto, Perekam? perekam}) async {
  t.view.physicalSize = const Size(393 * 3, 852 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        dataAwalProvider.overrideWithValue({...simpan.isi}),
        penyimpananProvider.overrideWithValue(simpan),
        kameraProvider.overrideWithValue(() async => foto),
        galeriProvider.overrideWithValue(() async => foto),
        if (perekam != null) perekamProvider.overrideWithValue(perekam),
        apiProvider.overrideWithValue(Api(Dio(BaseOptions(baseUrl: 'http://uji/api'))..httpClientAdapter = server)),
      ],
      child: const AplikasiJala(),
    ),
  );
  await t.pumpAndSettle();
}

Map<String, dynamic> produkUji(
  int id,
  String nama, {
  int harga = 38000,
  int? acuan = 42000,
  double stok = 46,
  String kategori = 'ikan',
  String penjual = 'H. Bahar',
  bool tersedia = true,
  String sumber = 'Data contoh',
}) => {
  'id': id,
  'nama': nama,
  'kategori': kategori,
  'satuan': 'kg',
  'harga': harga,
  'stok': stok,
  'tersedia': tersedia,
  'panen': 'Mendarat 05.40',
  'layak_sampai': 'Jumat 1 Jan',
  'sisa_hari': 3,
  'foto': null,
  'catatan': 'Catatan penjual',
  'rating': 4.9,
  'jumlah_ulasan': 312,
  'acuan': acuan == null ? null : {'harga': acuan, 'sumber': sumber, 'tanggal': '27 Des 2026', 'is_contoh': sumber == 'Data contoh'},
  'penjual': {'id': penjual.length, 'nama': penjual, 'peran': 'nelayan', 'lokasi': 'Barelang, Batam'},
};

Future<void> ketuk(WidgetTester t, String teks) async {
  await t.tap(find.text(teks).last);
  await t.pumpAndSettle();
}

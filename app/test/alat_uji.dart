import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jala/inti/api.dart';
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
  final Map<String, Jawab Function(Map<String, dynamic>)> rute = {};
  final List<(String, Map<String, dynamic>, String?)> masuk = [];
  bool mati = false;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? _, Future<void>? _) async {
    final isi = (o.data as Map?)?.cast<String, dynamic>() ?? {};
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

const otp = {'verifikasi_id': 'id-otp', 'simulasi': true, 'kode_demo': '123456', 'no_hp': '0812 •••• 0009'};

Future<void> bukaAplikasi(WidgetTester t, ServerUji server, PenyimpananUji simpan) async {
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
        apiProvider.overrideWithValue(Api(Dio(BaseOptions(baseUrl: 'http://uji/api'))..httpClientAdapter = server)),
      ],
      child: const AplikasiJala(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> ketuk(WidgetTester t, String teks) async {
  await t.tap(find.text(teks).last);
  await t.pumpAndSettle();
}

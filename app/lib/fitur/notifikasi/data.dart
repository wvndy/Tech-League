import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';

typedef Kabar = ({int id, String ikon, String judul, String isi, String waktu, bool baru, String? tujuan});
typedef Pemberitahuan = ({int baru, List<Kabar> data});

Pemberitahuan bacaPemberitahuan(Map<String, dynamic> j) => (
  baru: j['baru'] as int,
  data: [
    for (final k in j['data'] as List)
      (
        id: (k as Map)['id'] as int,
        ikon: k['ikon'] as String,
        judul: k['judul'] as String,
        isi: k['isi'] as String,
        waktu: k['waktu'] as String,
        baru: k['baru'] as bool,
        tujuan: k['tujuan'] as String?,
      ),
  ],
);

/// Selama ada lonceng di layar, kabar diambil lagi tiap 1 menit.
final pemberitahuanProvider = FutureProvider.autoDispose<Pemberitahuan>((ref) async {
  if (ref.watch(sesiProvider) == null) return Completer<Pemberitahuan>().future;
  final jeda = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(jeda.cancel);
  return bacaPemberitahuan(await ref.read(apiProvider).ambil('/pemberitahuan'));
});

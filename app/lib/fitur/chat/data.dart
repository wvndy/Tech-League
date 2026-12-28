import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';

typedef Obrolan = ({int id, String nama, String terakhir, String waktu, int baru});
typedef Pesan = ({int id, String isi, bool saya, bool disembunyikan});
typedef Percakapan = ({String nama, String keterangan, List<Pesan> pesan});

Percakapan bacaPercakapan(Map<String, dynamic> j) => (
  nama: j['nama'] as String,
  keterangan: j['keterangan'] as String,
  pesan: [
    for (final p in j['pesan'] as List)
      (id: (p as Map)['id'] as int, isi: p['isi'] as String, saya: p['saya'] as bool, disembunyikan: p['disembunyikan'] as bool),
  ],
);

final daftarObrolanProvider = FutureProvider.autoDispose<List<Obrolan>>((ref) async {
  if (ref.watch(sesiProvider) == null) return Completer<List<Obrolan>>().future;
  final j = await ref.read(apiProvider).ambil('/obrolan');
  return [
    for (final o in j['data'] as List)
      (id: (o as Map)['id'] as int, nama: o['nama'] as String, terakhir: o['terakhir'] as String, waktu: o['waktu'] as String, baru: o['baru'] as int),
  ];
});

/// Pesan lawan bicara masuk tanpa ditarik, karena diambil lagi tiap 5 detik selama layarnya terbuka.
final percakapanProvider = FutureProvider.autoDispose.family<Percakapan, int>((ref, id) async {
  if (ref.watch(sesiProvider) == null) return Completer<Percakapan>().future;
  final jeda = Timer(const Duration(seconds: 5), ref.invalidateSelf);
  ref.onDispose(jeda.cancel);
  return bacaPercakapan(await ref.read(apiProvider).ambil('/obrolan/$id'));
});

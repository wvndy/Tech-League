import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';
import '../belanja/model.dart';
import 'model.dart';

final tokoProvider = FutureProvider.autoDispose<Toko>((ref) async {
  // Setelah keluar tidak ada yang perlu diambil. Router segera menutup layar ini.
  if (ref.watch(sesiProvider) == null) return Completer<Toko>().future;
  return Toko.dariJson(await ref.read(apiProvider).ambil('/penjual/beranda'));
});

final produkSayaProvider = FutureProvider.autoDispose<List<Produk>>((ref) async {
  ref.watch(sesiProvider);
  return daftarProduk((await ref.read(apiProvider).ambil('/penjual/produk'))['data']);
});

final tawaranMasukProvider = FutureProvider.autoDispose<List<TawaranProduk>>((ref) async {
  ref.watch(sesiProvider);
  final jawab = await ref.read(apiProvider).ambil('/penjual/penawaran');
  return [for (final t in jawab['data'] as List) TawaranProduk.dariJson(t as Map<String, dynamic>)];
});

/// [status] berisi "perlu" atau "terkirim".
final daftarKirimanProvider = FutureProvider.autoDispose.family<List<Kiriman>, String>((ref, status) async {
  ref.watch(sesiProvider);
  return daftarKiriman((await ref.read(apiProvider).ambil('/penjual/pengiriman', {'status': status}))['data']);
});

final kirimanProvider = FutureProvider.autoDispose.family<Kiriman, int>((ref, id) async {
  ref.watch(sesiProvider);
  return Kiriman.dariJson((await ref.read(apiProvider).ambil('/penjual/pengiriman/$id'))['data'] as Map<String, dynamic>);
});

final aksiTokoProvider = Provider(AksiToko.new);

class AksiToko {
  AksiToko(this.ref);

  final Ref ref;

  /// Stok yang sedang dilihat ikut dikirim, supaya pesanan yang baru masuk tidak tertimpa.
  Future<void> ubahStok(Produk p, double stok) => _kerjakan(() => ref.read(apiProvider).taruh('/penjual/produk/${p.id}/stok', {'stok': stok, 'dari': p.stok}));

  /// Penjual mengantar sendiri: berangkat dulu, lalu tandai sampai.
  Future<void> berangkat(Kiriman k) => _kerjakan(() => ref.read(apiProvider).kirim('/penjual/pengiriman/${k.id}/kirim'));

  Future<void> sampai(Kiriman k) => _kerjakan(() => ref.read(apiProvider).kirim('/penjual/pengiriman/${k.id}/tiba'));

  Future<void> ubahOngkir(int ongkir) => _kerjakan(() => ref.read(apiProvider).taruh('/penjual/ongkir', {'ongkir': ongkir}));

  /// Menjawab satu penawaran tanpa agen.
  Future<void> jawab(int id, String keputusan, int? hargaBalik) =>
      _kerjakan(() => ref.read(apiProvider).kirim('/penjual/penawaran/$id/jawab', {'keputusan': keputusan, 'harga_balik': hargaBalik}));

  /// Data dimuat ulang juga saat gagal, karena keadaan di server bisa sudah berubah.
  Future<void> _kerjakan(Future<void> Function() minta) async {
    try {
      await minta();
    } finally {
      ref
        ..invalidate(tokoProvider)
        ..invalidate(produkSayaProvider)
        ..invalidate(tawaranMasukProvider)
        ..invalidate(daftarKirimanProvider)
        ..invalidate(kirimanProvider);
    }
  }
}

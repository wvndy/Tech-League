import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import 'model.dart';

typedef Saringan = ({String cari, String? kategori, bool ratingTinggi, String urut});

final katalogProvider = FutureProvider.autoDispose.family<List<Produk>, Saringan>((ref, s) async {
  final jawab = await ref.read(apiProvider).ambil('/produk', {
    'urut': s.urut,
    if (s.cari.isNotEmpty) 'cari': s.cari,
    'kategori': ?s.kategori,
    if (s.ratingTinggi) 'rating_min': '4.8',
  });
  return daftarProduk(jawab['data']);
});

final produkProvider = FutureProvider.autoDispose.family<Produk, int>(
  (ref, id) async => Produk.dariJson((await ref.read(apiProvider).ambil('/produk/$id'))['data'] as Map<String, dynamic>),
);

final penjualProvider = FutureProvider.autoDispose.family<ProfilPenjual, int>(
  (ref, id) async => ProfilPenjual.dariJson(await ref.read(apiProvider).ambil('/penjual/$id')),
);

final keranjangProvider = AsyncNotifierProvider<PengaturKeranjang, Keranjang>(PengaturKeranjang.new);

/// Harga dan total selalu dari server. HP hanya mengirim jumlah.
class PengaturKeranjang extends AsyncNotifier<Keranjang> {
  final Map<int, double> _tujuan = {};
  Future<void>? _antre;

  @override
  Future<Keranjang> build() async {
    final sesi = ref.watch(sesiProvider);
    _tujuan.clear();
    if (sesi?.peran != Peran.pembeli) return const Keranjang([], 0, 0);
    return Keranjang.dariJson(await ref.read(apiProvider).ambil('/keranjang'));
  }

  /// Tampilan berubah seketika. Permintaan dikirim satu per satu, jadi ketukan cepat tidak saling menyalip.
  Future<void> ubah(int produkId, double jumlah) {
    _tujuan[produkId] = jumlah;
    state = AsyncData(state.requireValue.dengan(_tujuan));
    return _antre ??= _kirim().whenComplete(() => _antre = null);
  }

  Future<void> _kirim() async {
    final sesi = ref.read(sesiProvider);
    while (_tujuan.isNotEmpty) {
      final MapEntry(key: id, value: jumlah) = _tujuan.entries.first;
      try {
        final jawab = await ref.read(apiProvider).taruh('/keranjang/$id', {'jumlah': jumlah});
        if (ref.read(sesiProvider) != sesi) return;
        if (_tujuan[id] == jumlah) _tujuan.remove(id);
        state = AsyncData(Keranjang.dariJson(jawab).dengan(_tujuan));
      } on GalatApi {
        // Kembali ke isi terakhir dari server.
        if (ref.read(sesiProvider) != sesi) return;
        _tujuan.clear();
        state = AsyncData(state.requireValue.dengan(_tujuan));
        rethrow;
      }
    }
  }
}

final alamatProvider = AsyncNotifierProvider<PengaturAlamat, List<Alamat>>(PengaturAlamat.new);

class PengaturAlamat extends AsyncNotifier<List<Alamat>> {
  @override
  Future<List<Alamat>> build() async {
    if (ref.watch(sesiProvider)?.peran != Peran.pembeli) return const [];
    return _baca(await ref.read(apiProvider).ambil('/alamat'));
  }

  List<Alamat> _baca(Map<String, dynamic> j) => [for (final a in j['alamat'] as List) Alamat.dariJson(a as Map<String, dynamic>)];

  Future<void> tambah(String nama, String alamat) async =>
      state = AsyncData(_baca(await ref.read(apiProvider).kirim('/alamat', {'nama': nama, 'alamat': alamat})));

  Future<void> jadikanUtama(int id) async => state = AsyncData(_baca(await ref.read(apiProvider).kirim('/alamat/$id/utama')));
}

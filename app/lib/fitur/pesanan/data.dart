import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';
import '../belanja/data.dart';
import 'model.dart';

/// Kosong berarti server yang memilih.
typedef PilihanCheckout = ({String? tanggal, String? slot, String? kurir});

final checkoutProvider = FutureProvider.autoDispose.family<Checkout, PilihanCheckout>(
  (ref, p) async => Checkout.dariJson(await ref.read(apiProvider).ambil('/checkout', {'tanggal': ?p.tanggal, 'slot': ?p.slot, 'kurir': ?p.kurir})),
);

/// [status] berisi "berjalan", "selesai", atau kosong untuk semua.
final daftarPesananProvider = FutureProvider.autoDispose.family<List<Pesanan>, String?>((ref, status) async {
  ref.watch(sesiProvider);
  final jawab = await ref.read(apiProvider).ambil('/pesanan', {'status': ?status});
  return [for (final p in jawab['data'] as List) Pesanan.dariJson(p as Map<String, dynamic>)];
});

final pesananProvider = FutureProvider.autoDispose.family<Pesanan, int>((ref, id) async {
  ref.watch(sesiProvider);
  return Pesanan.dariJson((await ref.read(apiProvider).ambil('/pesanan/$id'))['data'] as Map<String, dynamic>);
});

/// Kamera untuk foto bukti. Dikecilkan supaya cepat terkirim. Kosong jika dibatalkan.
final kameraProvider = Provider<AmbilFoto>(
  (_) =>
      () => _foto(ImageSource.camera),
);

/// Hanya untuk foto listing. Foto bukti penerimaan harus dari kamera.
final galeriProvider = Provider<AmbilFoto>(
  (_) =>
      () => _foto(ImageSource.gallery),
);

typedef AmbilFoto = Future<Uint8List?> Function();

Future<Uint8List?> _foto(ImageSource sumber) async {
  final foto = await ImagePicker().pickImage(source: sumber, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
  return foto?.readAsBytes();
}

final aksiPesananProvider = Provider(AksiPesanan.new);

class AksiPesanan {
  AksiPesanan(this.ref);

  final Ref ref;

  /// Total yang sedang dilihat ikut dikirim, supaya server menolak jika sudah berubah.
  Future<Pesanan> buat(Checkout c) async {
    final baru = await _kerjakan(() => _api.kirim('/pesanan', {'tanggal': c.tanggal, 'slot': c.slot, 'kurir': c.kurir, 'total': c.total}));
    ref
      ..invalidate(keranjangProvider)
      ..invalidate(katalogProvider)
      ..invalidate(produkProvider)
      ..invalidate(penjualProvider);
    return baru;
  }

  Future<Pesanan> bayar(Pesanan p, String metode) => _kerjakan(() => _api.kirim('/pesanan/${p.id}/bayar', {'metode': metode, 'total': p.total}));

  Future<Pesanan> majukanKurir(Pesanan p) => _kerjakan(() => _api.kirim('/pesanan/${p.id}/simulasi-kurir', {'dari': p.kodeStatus}));

  Future<Pesanan> terima(Pesanan p, Uint8List foto) => _kerjakan(() => _api.unggah('/pesanan/${p.id}/terima', {'dingin': '1', 'berat': '1'}, foto));

  Future<Pesanan> lapor(Pesanan p, String alasan, String keterangan, Uint8List foto) =>
      _kerjakan(() => _api.unggah('/pesanan/${p.id}/lapor', {'alasan': alasan, 'keterangan': keterangan}, foto));

  /// Benar jika semua barang masuk keranjang.
  Future<bool> beliLagi(Pesanan p) async {
    final jawab = await _api.kirim('/pesanan/${p.id}/beli-lagi');
    ref.invalidate(keranjangProvider);
    return jawab['masuk'] == jawab['semua'];
  }

  Api get _api => ref.read(apiProvider);

  /// Daftar dan rincian dimuat ulang, juga saat gagal, karena statusnya bisa sudah berubah di server.
  Future<Pesanan> _kerjakan(Future<Map<String, dynamic>> Function() minta) async {
    try {
      return Pesanan.dariJson((await minta())['data'] as Map<String, dynamic>);
    } finally {
      ref
        ..invalidate(daftarPesananProvider)
        ..invalidate(pesananProvider);
    }
  }
}

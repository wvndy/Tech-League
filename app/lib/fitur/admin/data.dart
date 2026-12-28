import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';
import 'model.dart';

final ringkasanAdminProvider = FutureProvider.autoDispose<RingkasanAdmin>((ref) async {
  if (ref.watch(sesiProvider) == null) return Completer<RingkasanAdmin>().future;
  return RingkasanAdmin.dariJson(await ref.read(apiProvider).ambil('/admin/kasus'));
});

/// Kasus yang belum pernah diperiksa langsung diserahkan ke agen. Selama agen bekerja, isinya diambil tiap 1 detik.
final detailKasusProvider = FutureProvider.autoDispose.family<DetailKasus, int>((ref, id) async {
  ref.watch(sesiProvider);
  final api = ref.read(apiProvider);
  var isi = (await api.ambil('/admin/kasus/$id'))['data'] as Map<String, dynamic>;
  String? galat;
  if (isi['terbuka'] == true && isi['run'] == null) {
    try {
      isi = (await api.kirim('/admin/kasus/$id/periksa'))['data'] as Map<String, dynamic>;
    } on GalatApi catch (e) {
      galat = e.pesan;
    }
  }
  final detail = DetailKasus.dariJson(isi, galatAgen: galat);
  if (detail.agenBekerja && ref.mounted) {
    final jeda = Timer(const Duration(seconds: 1), ref.invalidateSelf);
    ref.onDispose(jeda.cancel);
  }
  return detail;
});

final tindakanProvider = FutureProvider.autoDispose<List<TindakanKasus>>((ref) async {
  ref.watch(sesiProvider);
  return bacaTindakan((await ref.read(apiProvider).ambil('/admin/tindakan'))['data']);
});

/// [pelaku]: semua, agen, admin, atau sistem.
final auditProvider = FutureProvider.autoDispose.family<AuditLog, String>((ref, pelaku) async {
  ref.watch(sesiProvider);
  return AuditLog.dariJson(await ref.read(apiProvider).ambil('/admin/audit', {'pelaku': pelaku}));
});

final aksiAdminProvider = Provider(AksiAdmin.new);

class AksiAdmin {
  AksiAdmin(this.ref);

  final Ref ref;

  Future<void> periksaLagi(Kasus k) => _kerjakan('/admin/kasus/${k.id}/periksa');

  /// [arahan]: pantau atau tindak. Belum ada tindakan yang dijalankan.
  Future<void> arahkan(Kasus k, String arahan) => _kerjakan('/admin/kasus/${k.id}/arahan', {'arahan': arahan});

  /// [putusan]: refund atau terus. Jumlah dana yang dilihat ikut dikirim untuk dicocokkan server.
  Future<void> putuskan(DetailKasus d, String putusan) =>
      _kerjakan('/admin/kasus/${d.kasus.id}/putus', {'putusan': putusan, 'total': d.dana, 'konfirmasi': true});

  Future<void> jalankan(Iterable<String> pilih, Iterable<String> konfirmasi) => _kerjakan('/admin/tindakan/jalankan', {
    'pilih': [...pilih],
    'konfirmasi': [...konfirmasi],
  });

  /// Data dimuat ulang juga saat gagal, karena keadaan di server bisa sudah berubah.
  Future<void> _kerjakan(String jalur, [Map<String, dynamic>? isi]) async {
    try {
      await ref.read(apiProvider).kirim(jalur, isi);
    } finally {
      ref
        ..invalidate(ringkasanAdminProvider)
        ..invalidate(detailKasusProvider)
        ..invalidate(tindakanProvider)
        ..invalidate(auditProvider);
    }
  }
}

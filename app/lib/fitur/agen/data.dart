import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';
import '../belanja/data.dart';
import '../penjual/data.dart';
import 'model.dart';

/// [galat] adalah masalah koneksi atau penolakan server, bukan alasan gagal dari agen.
typedef KeadaanAgen = ({RunAgen? run, bool mengirim, String? galat});

final agenProvider = NotifierProvider<PengaturAgen, KeadaanAgen>(PengaturAgen.new);

class PengaturAgen extends Notifier<KeadaanAgen> {
  static const _kosong = (run: null, mengirim: false, galat: null);
  Timer? _jeda;

  @override
  KeadaanAgen build() {
    // Ganti akun berarti percakapan baru.
    ref.watch(sesiProvider);
    ref.onDispose(() => _jeda?.cancel());
    return _kosong;
  }

  void baru() {
    _jeda?.cancel();
    state = _kosong;
  }

  /// [lanjutkan] meneruskan percakapan yang sama, misalnya untuk mengubah draf.
  Future<bool> mulai(String masukan, {String? lanjutkan}) => _kirim('/agent/runs', {'masukan': masukan, 'lanjutkan': ?lanjutkan});

  Future<bool> jawab(String jawaban) => _kirim('/agent/runs/${state.run!.id}/jawab', {'jawaban': jawaban});

  /// Agen penawaran menilai semua penawaran yang menunggu untuk satu produk.
  Future<bool> nilai(int produkId) => _kirim('/penjual/penawaran/nilai', {'produk_id': produkId});

  Future<bool> ubahJawaban(Rekomendasi r, int penawaranId, String keputusan, int? hargaBalik) =>
      _kirim('/penjual/approvals/${r.id}/jawaban', {'penawaran_id': penawaranId, 'keputusan': keputusan, 'harga_balik': hargaBalik}, true);

  Future<bool> setujuiJawaban(Rekomendasi r) async {
    final berhasil = await _kirim('/approvals/${r.id}/setujui', {'total': r.hasil});
    ref
      ..invalidate(tawaranMasukProvider)
      ..invalidate(tokoProvider);
    return berhasil;
  }

  /// Total yang sedang dilihat ikut dikirim, supaya server menolak jika drafnya sudah berubah.
  Future<bool> setujui(Draf draf) async {
    final berhasil = await _kirim('/approvals/${draf.id}/setujui', {'total': draf.total});
    if (berhasil) {
      ref
        ..invalidate(katalogProvider)
        ..invalidate(produkProvider)
        ..invalidate(penjualProvider)
        ..invalidate(keranjangProvider);
    }
    return berhasil;
  }

  Future<bool> tolak(String id) => _kirim('/approvals/$id/tolak');

  Future<bool> _kirim(String jalur, [Map<String, dynamic>? isi, bool ubah = false]) async {
    if (state.mengirim) return false;
    _jeda?.cancel();
    final sesi = ref.read(sesiProvider);
    state = (run: state.run, mengirim: true, galat: null);
    try {
      final api = ref.read(apiProvider);
      final jawab = await (ubah ? api.taruh(jalur, isi!) : api.kirim(jalur, isi));
      if (!ref.mounted || ref.read(sesiProvider) != sesi) return false;
      _terima(jawab);
      return true;
    } on GalatApi catch (e) {
      if (!ref.mounted || ref.read(sesiProvider) != sesi) return false;
      // Draf yang berubah dikirim bersama penolakannya.
      final baru = e.data['data'];
      state = (run: baru is Map<String, dynamic> ? RunAgen.dariJson(baru) : state.run, mengirim: false, galat: e.pesan);
      _jadwalkan();
      return false;
    }
  }

  void _terima(Map<String, dynamic> jawab) {
    state = (run: RunAgen.dariJson(jawab['data'] as Map<String, dynamic>), mengirim: false, galat: null);
    _jadwalkan();
  }

  /// Selama agen bekerja, langkah terbaru diambil tiap 1 detik.
  void _jadwalkan() {
    _jeda?.cancel();
    if (state.run?.status == StatusRun.berjalan) _jeda = Timer(const Duration(seconds: 1), _segarkan);
  }

  Future<void> _segarkan() async {
    final id = state.run?.id;
    if (id == null) return;
    bool basi() => !ref.mounted || state.run?.id != id || state.mengirim;
    try {
      final jawab = await ref.read(apiProvider).ambil('/agent/runs/$id');
      if (!basi()) _terima(jawab);
    } on GalatApi catch (e) {
      if (basi()) return;
      state = (run: state.run, mengirim: false, galat: e.pesan);
      // Koneksi putus sebentar tidak menghentikan pantauan. Agen tetap bekerja di server.
      if (e.kode == null || e.kode! >= 500) _jadwalkan();
    }
  }
}

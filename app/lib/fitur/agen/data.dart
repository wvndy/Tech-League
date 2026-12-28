import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';
import '../belanja/data.dart';
import '../penjual/data.dart';
import 'model.dart';

/// [galat] adalah masalah koneksi atau penolakan server, bukan alasan gagal dari agen.
typedef KeadaanAgen = ({RunAgen? run, bool mengirim, String? galat});

final agenProvider = NotifierProvider<PengaturAgen, KeadaanAgen>(PengaturAgen.new);

/// Agen listing punya percakapan sendiri, supaya tidak menimpa rekomendasi penawaran.
final listingProvider = NotifierProvider<PengaturAgen, KeadaanAgen>(PengaturAgen.new);

class PengaturAgen extends Notifier<KeadaanAgen> {
  static const _kosong = (run: null, mengirim: false, galat: null);

  /// Benar kalau kiriman terakhir gagal karena server tidak terjangkau.
  bool tanpaSinyal = false;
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

  /// Agen listing membaca foto, lalu [suara] atau [teks].
  Future<bool> bacaListing(Uint8List foto, {Uint8List? suara, String? teks}) =>
      _jalankan((api) => api.unggah('/penjual/listing/nilai', {if (suara == null) 'teks': teks!}, foto, suara: suara));

  Future<bool> susunUlangListing(String perubahan) => _kirim('/penjual/listing/nilai', {'teks': perubahan, 'lanjutkan': state.run!.id});

  Future<bool> ubahHarga(DrafListing l, int harga) => _kirim('/penjual/approvals/${l.id}/listing', {'harga': harga}, true);

  Future<bool> terbitkan(DrafListing l) async {
    final berhasil = await _kirim('/approvals/${l.id}/setujui', {'total': l.hasil});
    ref
      ..invalidate(produkSayaProvider)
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

  Future<bool> _kirim(String jalur, [Map<String, dynamic>? isi, bool ubah = false]) =>
      _jalankan((api) => ubah ? api.taruh(jalur, isi!) : api.kirim(jalur, isi));

  Future<bool> _jalankan(Future<Map<String, dynamic>> Function(Api) minta) async {
    if (state.mengirim) return false;
    _jeda?.cancel();
    final sesi = ref.read(sesiProvider);
    state = (run: state.run, mengirim: true, galat: null);
    tanpaSinyal = false;
    try {
      final jawab = await minta(ref.read(apiProvider));
      if (!ref.mounted || ref.read(sesiProvider) != sesi) return false;
      _terima(jawab);
      return true;
    } on GalatApi catch (e) {
      if (!ref.mounted || ref.read(sesiProvider) != sesi) return false;
      tanpaSinyal = e.kode == null;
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

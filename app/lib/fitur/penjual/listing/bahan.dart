import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../../../inti/sesi.dart';

/// Foto dan cerita yang belum atau sudah dikirim. Disimpan di luar layar, supaya tidak hilang saat pengiriman gagal.
typedef Bahan = ({Uint8List? foto, Uint8List? suara, String teks});

final bahanProvider = NotifierProvider<PengaturBahan, Bahan>(PengaturBahan.new);

class PengaturBahan extends Notifier<Bahan> {
  @override
  Bahan build() {
    ref.watch(sesiProvider);
    return (foto: null, suara: null, teks: '');
  }

  void foto(Uint8List v) => state = (foto: v, suara: state.suara, teks: state.teks);
  void suara(Uint8List? v) => state = (foto: state.foto, suara: v, teks: state.teks);
  void teks(String v) => state = (foto: state.foto, suara: state.suara, teks: v);
  void kosongkan() => state = (foto: null, suara: null, teks: '');
}

final perekamProvider = Provider.autoDispose<Perekam>((ref) {
  final perekam = PerekamHp();
  ref.onDispose(perekam.tutup);
  return perekam;
});

abstract interface class Perekam {
  /// Salah jika izin mikrofon ditolak.
  Future<bool> mulai();

  /// Kerasnya suara dari mikrofon, 0 sampai 1.
  Stream<double> get volume;

  Future<Uint8List?> selesai();
  Future<void> tutup();
}

class PerekamHp implements Perekam {
  AudioRecorder? _dibuat;

  /// Perekam baru dibuat saat mikrofon pertama kali ditekan.
  AudioRecorder get _rekam => _dibuat ??= AudioRecorder();

  @override
  Future<bool> mulai() async {
    if (!await _rekam.hasPermission()) return false;
    final letak = '${Directory.systemTemp.path}/jala-${DateTime.now().millisecondsSinceEpoch}.m4a';
    // Satu saluran 32 kbps cukup untuk ucapan. 60 detik sekitar 250 KB.
    await _rekam.start(const RecordConfig(bitRate: 32000, sampleRate: 16000, numChannels: 1), path: letak);
    return true;
  }

  @override
  Stream<double> get volume => _rekam.onAmplitudeChanged(const Duration(milliseconds: 120)).map((a) => ((a.current + 50) / 50).clamp(0, 1).toDouble());

  @override
  Future<Uint8List?> selesai() async {
    final letak = await _rekam.stop();
    if (letak == null) return null;
    final berkas = File(letak);
    if (!await berkas.exists()) return null;
    final isi = await berkas.readAsBytes();
    await berkas.delete();
    return isi.isEmpty ? null : isi;
  }

  @override
  Future<void> tutup() async {
    await _dibuat?.cancel();
    await _dibuat?.dispose();
  }
}

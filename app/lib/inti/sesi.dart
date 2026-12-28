import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';
import 'penyimpanan.dart';
import 'peran.dart';

typedef Sesi = ({String token, Peran peran});
typedef DataOtp = ({String id, String email});

final sesiProvider = NotifierProvider<PengaturSesi, Sesi?>(PengaturSesi.new);

/// Peran yang dipilih di layar 02.
final peranPilihanProvider = NotifierProvider<PeranPilihan, Peran>(PeranPilihan.new);

/// Verifikasi yang sedang berjalan di layar 05.
final otpProvider = NotifierProvider<PengaturOtp, DataOtp?>(PengaturOtp.new);

class PeranPilihan extends Notifier<Peran> {
  @override
  Peran build() => Peran.pembeli;
  void pilih(Peran peran) => state = peran;
}

class PengaturOtp extends Notifier<DataOtp?> {
  @override
  DataOtp? build() => null;

  void terima(Map<String, dynamic> data) => state = (id: data['verifikasi_id'] as String, email: data['email'] as String);
}

class PengaturSesi extends Notifier<Sesi?> {
  Api get _api => ref.read(apiProvider);

  @override
  Sesi? build() {
    final awal = ref.read(dataAwalProvider);
    final token = awal['token'];
    final peran = Peran.values.asNameMap()[awal['peran']];
    _api.saatSesiBerakhir = _hapus;
    if (token == null || peran == null) return null;
    _api.token = token;
    return (token: token, peran: peran);
  }

  /// Dipanggil dengan jawaban /masuk atau /otp/verifikasi.
  Future<void> mulai(Map<String, dynamic> jawab) async {
    final token = jawab['token'] as String;
    final peran = Peran.values.byName((jawab['user'] as Map)['peran'] as String);
    final simpan = ref.read(penyimpananProvider);
    await simpan.tulis('token', token);
    await simpan.tulis('peran', peran.name);
    // Dipakai untuk memisahkan draf offline tiap akun.
    await simpan.tulis('uid', '${(jawab['user'] as Map)['id']}');
    _api.token = token;
    state = (token: token, peran: peran);
  }

  Future<void> keluar() async {
    try {
      await _api.kirim('/keluar');
    } on GalatApi {
      // Tetap keluar dari HP ini walau server tidak terjangkau.
    }
    await _hapus();
  }

  Future<void> _hapus() async {
    _api.token = null;
    state = null;
    final simpan = ref.read(penyimpananProvider);
    await simpan.hapus('token');
    await simpan.hapus('peran');
    await simpan.hapus('uid');
  }
}

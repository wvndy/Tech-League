import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Token dan setelan disimpan terenkripsi di HP.
class Penyimpanan {
  const Penyimpanan();
  static const _aman = FlutterSecureStorage();

  Future<Map<String, String>> bacaSemua() => _aman.readAll();
  Future<void> tulis(String kunci, String nilai) => _aman.write(key: kunci, value: nilai);
  Future<void> hapus(String kunci) => _aman.delete(key: kunci);
}

final penyimpananProvider = Provider((ref) => const Penyimpanan());

/// Isi penyimpanan saat aplikasi dibuka. Diisi di main.dart.
final dataAwalProvider = Provider<Map<String, String>>((ref) => const {});

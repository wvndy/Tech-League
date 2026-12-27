import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Alamat server diisi saat build: --dart-define=API_URL=https://.../api
/// Bawaannya 10.0.2.2, yaitu laptop jika dilihat dari emulator Android.
const alamatApi = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8000/api');

class GalatApi implements Exception {
  const GalatApi(this.pesan, {this.kode, this.data = const {}});

  final String pesan;
  final int? kode;
  final Map<String, dynamic> data;

  /// Pesan validasi Laravel untuk satu kolom.
  String? kolom(String nama) {
    final galat = data['errors'];
    final daftar = galat is Map ? galat[nama] : null;
    return daftar is List && daftar.isNotEmpty ? '${daftar.first}' : null;
  }

  @override
  String toString() => pesan;
}

class Api {
  Api(this._dio);

  final Dio _dio;
  String? token;
  VoidCallback? saatSesiBerakhir;

  Future<Map<String, dynamic>> ambil(String jalur, [Map<String, String>? saring]) => _minta('GET', jalur, null, saring);
  Future<Map<String, dynamic>> kirim(String jalur, [Map<String, dynamic>? isi]) => _minta('POST', jalur, isi);
  Future<Map<String, dynamic>> taruh(String jalur, Map<String, dynamic> isi) => _minta('PUT', jalur, isi);

  Future<Map<String, dynamic>> unggah(String jalur, Map<String, String> isi, List<int> foto, {List<int>? suara}) => _minta(
    'POST',
    jalur,
    FormData.fromMap({
      ...isi,
      'foto': MultipartFile.fromBytes(foto, filename: 'foto.jpg'),
      if (suara != null) 'suara': MultipartFile.fromBytes(suara, filename: 'suara.m4a'),
    }),
  );

  Future<Map<String, dynamic>> _minta(String cara, String jalur, [Object? isi, Map<String, String>? saring]) async {
    final tokenDipakai = token;
    try {
      final jawab = await _dio.request<Object?>(
        jalur,
        data: isi,
        queryParameters: saring,
        options: Options(method: cara, headers: {'Accept': 'application/json', if (tokenDipakai != null) 'Authorization': 'Bearer $tokenDipakai'}),
      );
      final data = jawab.data;
      if (data is Map<String, dynamic>) return data;
      throw const GalatApi('Jawaban server tidak dikenali. Periksa alamat API.');
    } on DioException catch (e) {
      final kode = e.response?.statusCode;
      final mentah = e.response?.data;
      final data = mentah is Map<String, dynamic> ? mentah : const <String, dynamic>{};
      // Hanya token yang masih dipakai yang boleh mengakhiri sesi.
      if (kode == 401 && tokenDipakai != null && tokenDipakai == token) saatSesiBerakhir?.call();
      throw GalatApi(_pesan(e, kode, data), kode: kode, data: data);
    }
  }

  static String _pesan(DioException e, int? kode, Map<String, dynamic> data) {
    if (kode == null) {
      return switch (e.type) {
        DioExceptionType.connectionTimeout || DioExceptionType.receiveTimeout || DioExceptionType.sendTimeout => 'Server terlalu lama menjawab. Coba lagi.',
        _ => 'Tidak bisa terhubung ke server. Periksa internetmu.',
      };
    }
    if (kode == 401) return 'Sesi berakhir. Masuk lagi.';
    if (kode == 429 && data['message'] == 'Too Many Attempts.') return 'Terlalu banyak percobaan. Tunggu sebentar.';
    if (kode >= 500) return 'Server sedang bermasalah. Coba lagi.';
    return '${data['message'] ?? 'Permintaan ditolak.'}';
  }
}

final apiProvider = Provider(
  (ref) => Api(
    Dio(
      BaseOptions(
        baseUrl: alamatApi,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 20),
      ),
    ),
  ),
);

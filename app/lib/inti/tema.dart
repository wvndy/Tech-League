import 'package:flutter/material.dart';

/// Satu-satunya tempat warna ditulis. Nilainya dari :root dan
/// [data-theme=dark] di docs/jala-ui/sumber/style.css. Kaca dan lembar dibuat
/// lebih pekat dari acuan supaya teks di belakangnya tidak tembus.
@immutable
class WarnaJala extends ThemeExtension<WarnaJala> {
  const WarnaJala({
    required this.latar,
    required this.permukaan,
    required this.isian,
    required this.isian2,
    required this.tinta,
    required this.tinta2,
    required this.garis,
    required this.utama,
    required this.diUtama,
    required this.utamaTinta,
    required this.utamaLembut,
    required this.navy,
    required this.diNavy,
    required this.kuningLembut,
    required this.kuningTinta,
    required this.merah,
    required this.merahLembut,
    required this.kaca,
    required this.kacaTepi,
    required this.kacaUtama,
    required this.kacaRendah,
    required this.lembar,
    required this.pil,
    required this.bayangan,
    required this.tirai,
    required this.kenop,
    required this.logo,
    required this.hijau,
    required this.kuning,
    required this.diKuning,
  });

  final Color latar, permukaan, isian, isian2, tinta, tinta2, garis;
  final Color utama, diUtama, utamaTinta, utamaLembut, navy, diNavy;
  final Color kuningLembut, kuningTinta, merah, merahLembut;
  final Color kaca, kacaTepi, kacaUtama, kacaRendah, lembar, pil, bayangan, tirai, kenop, logo;
  final Color hijau, kuning, diKuning;

  static const terang = WarnaJala(
    latar: Color(0xFFF5F8FA),
    permukaan: Color(0xFFFFFFFF),
    isian: Color(0xFFE6EDF1),
    isian2: Color(0xFFD8E3E9),
    tinta: Color(0xFF0E2A3D),
    tinta2: Color(0xFF48606F),
    garis: Color(0x21123B5D),
    utama: Color(0xFF087E8B),
    diUtama: Color(0xFFFFFFFF),
    utamaTinta: Color(0xFF06636D),
    utamaLembut: Color(0xFFDCEFF0),
    navy: Color(0xFF123B5D),
    diNavy: Color(0xFFFFFFFF),
    kuningLembut: Color(0xFFFCEFD9),
    kuningTinta: Color(0xFF7E4500),
    merah: Color(0xFFB3261E),
    merahLembut: Color(0xFFFBE7E5),
    kaca: Color(0xE3FFFFFF),
    kacaTepi: Color(0xF2FFFFFF),
    kacaUtama: Color(0xE6087E8B),
    kacaRendah: Color(0x73FFFFFF),
    lembar: Color(0xF2F5F8FA),
    pil: Color(0xFFDCEFF0),
    bayangan: Color(0x290E2A3D),
    tirai: Color(0x5705141E),
    kenop: Color(0xFFFFFFFF),
    logo: Color(0xFF20B2AA),
    hijau: Color(0xFF0D6647),
    kuning: Color(0xFFF4A340),
    diKuning: Color(0xFF2B1700),
  );

  static const gelap = WarnaJala(
    latar: Color(0xFF07131B),
    permukaan: Color(0xFF10212C),
    isian: Color(0xFF1A303D),
    isian2: Color(0xFF264150),
    tinta: Color(0xFFEDF5F8),
    tinta2: Color(0xFFA8BEC9),
    garis: Color(0x1FFFFFFF),
    utama: Color(0xFF20B2AA),
    diUtama: Color(0xFF032322),
    utamaTinta: Color(0xFF6BD8D1),
    utamaLembut: Color(0xFF10393C),
    navy: Color(0xFFD7E8F2),
    diNavy: Color(0xFF0E2A3D),
    kuningLembut: Color(0xFF3A2A12),
    kuningTinta: Color(0xFFFFCB85),
    merah: Color(0xFFFF9C93),
    merahLembut: Color(0xFF431E1B),
    kaca: Color(0xE80C1B25),
    kacaTepi: Color(0x57FFFFFF),
    kacaUtama: Color(0xE620B2AA),
    kacaRendah: Color(0x1FFFFFFF),
    lembar: Color(0xF2091822),
    pil: Color(0xFF10393C),
    bayangan: Color(0x73000000),
    tirai: Color(0x5705141E),
    kenop: Color(0xFFFFFFFF),
    logo: Color(0xFF20B2AA),
    hijau: Color(0xFF6FD6AC),
    kuning: Color(0xFFF4A340),
    diKuning: Color(0xFF2B1700),
  );

  @override
  WarnaJala copyWith() => this;

  @override
  WarnaJala lerp(WarnaJala? other, double t) => t < .5 ? this : other ?? this;
}

/// Tingkatan teks mengikuti kelas .lt .t1 .t2 .t3 .hl .sub .foot di style.css,
/// satu tingkat lebih kecil daripada acuan atas permintaan pemilik.
abstract final class Teks {
  static const _inter = 'Inter';
  static const besar = TextStyle(fontFamily: _inter, fontSize: 34, height: 38 / 34, fontWeight: FontWeight.w700, letterSpacing: -1.2);
  static const lt = TextStyle(fontFamily: _inter, fontSize: 28, height: 33 / 28, fontWeight: FontWeight.w700, letterSpacing: -.75);
  static const t1 = TextStyle(fontFamily: _inter, fontSize: 24, height: 29 / 24, fontWeight: FontWeight.w700, letterSpacing: -.56);
  static const t2 = TextStyle(fontFamily: _inter, fontSize: 19, height: 24 / 19, fontWeight: FontWeight.w700, letterSpacing: -.33);
  static const t3 = TextStyle(fontFamily: _inter, fontSize: 17.5, height: 22 / 17.5, fontWeight: FontWeight.w600, letterSpacing: -.2);
  static const isi = TextStyle(fontFamily: _inter, fontWeight: FontWeight.w400, fontSize: 15, height: 20 / 15, letterSpacing: 0);
  static const hl = TextStyle(fontFamily: _inter, fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const sub = TextStyle(fontFamily: _inter, fontWeight: FontWeight.w400, fontSize: 13.5, height: 18 / 13.5, letterSpacing: 0);
  static const foot = TextStyle(fontFamily: _inter, fontWeight: FontWeight.w400, fontSize: 12, height: 16 / 12, letterSpacing: 0);
  static const kode = TextStyle(fontFamily: 'monospace', fontSize: 11, height: 15 / 11, letterSpacing: 0);
  static const tab = TextStyle(fontFamily: _inter, fontSize: 10.5, height: 13 / 10.5, fontWeight: FontWeight.w600, letterSpacing: 0);
}

ThemeData temaJala(Brightness kecerahan) {
  final w = kecerahan == Brightness.dark ? WarnaJala.gelap : WarnaJala.terang;
  return ThemeData(
    brightness: kecerahan,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: w.latar,
    colorScheme: ColorScheme.fromSeed(
      seedColor: w.utama,
      brightness: kecerahan,
      primary: w.utama,
      onPrimary: w.diUtama,
      surface: w.permukaan,
      onSurface: w.tinta,
      error: w.merah,
    ),
    textTheme: TextTheme(bodyMedium: Teks.isi.copyWith(color: w.tinta)),
    textSelectionTheme: TextSelectionThemeData(cursorColor: w.utama, selectionHandleColor: w.utama),
    splashFactory: NoSplash.splashFactory,
    extensions: [w],
  );
}

extension AmbilWarna on BuildContext {
  WarnaJala get w => Theme.of(this).extension<WarnaJala>()!;
}

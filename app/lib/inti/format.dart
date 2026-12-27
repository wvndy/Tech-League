/// 38000 menjadi "Rp38.000".
String rupiah(int n) => '${n < 0 ? '−' : ''}Rp${ribuan(n.abs())}';

String ribuan(int n) => '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

/// 2.0 menjadi "2", 1.5 menjadi "1,5".
String angka(num n) => (n == n.roundToDouble() ? '${n.round()}' : '$n').replaceAll('.', ',');

/// Membaca angka yang diketik. "25,5" dan "25.5" menjadi 25.5, "1.000" menjadi 1000.
double? bacaAngka(String teks) {
  final t = teks.trim();
  return double.tryParse((RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(t) ? t.replaceAll('.', '') : t).replaceAll(',', '.'));
}

/// Dua huruf untuk avatar. "H. Bahar" menjadi HB, "Koperasi Tani Makmur" menjadi TM.
String inisialNama(String nama) {
  final kata = nama.split(RegExp(r'[\s.]+')).where((k) => k.isNotEmpty).toList();
  final dua = kata.length > 2 ? kata.sublist(kata.length - 2) : kata;
  return dua.map((k) => k[0].toUpperCase()).join();
}

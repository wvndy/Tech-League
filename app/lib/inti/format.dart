/// 38000 menjadi "Rp38.000".
String rupiah(int n) => '${n < 0 ? '−' : ''}Rp${ribuan(n.abs())}';

String ribuan(int n) => '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

/// 2.0 menjadi "2", 1.5 menjadi "1,5".
String angka(num n) => (n == n.roundToDouble() ? '${n.round()}' : '$n').replaceAll('.', ',');

/// Dua huruf untuk avatar. "H. Bahar" menjadi HB, "Koperasi Tani Makmur" menjadi TM.
String inisialNama(String nama) {
  final kata = nama.split(RegExp(r'[\s.]+')).where((k) => k.isNotEmpty).toList();
  final dua = kata.length > 2 ? kata.sublist(kata.length - 2) : kata;
  return dua.map((k) => k[0].toUpperCase()).join();
}

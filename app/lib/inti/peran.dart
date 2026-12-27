/// Lima peran JALA beserta teks layar 02 dan akun demonya.
enum Peran {
  pembeli('Pembeli', 'Belanja untuk warung atau dapur', 'cart', '0812 0000 0001'),
  petani('Petani', 'Jual hasil panen', 'leaf', '0812 0000 0002'),
  nelayan('Nelayan', 'Jual hasil tangkapan', 'fish', '0812 0000 0003'),
  koperasi('Koperasi', 'Kelola hasil anggota binaan', 'users', '0812 0000 0004'),
  admin('Admin', 'Awasi harga dan transaksi', 'shield', '0812 0000 0005');

  const Peran(this.label, this.keterangan, this.ikon, this.hpDemo);

  final String label, keterangan, ikon, hpDemo;

  bool get penjual => this == petani || this == nelayan || this == koperasi;

  /// Akun demo dibuat oleh seeder backend dan memang untuk umum.
  String get emailDemo => '$name@jala.test';
  static const sandiDemo = 'contoh1234';
}

typedef TabJala = ({String ikon, String label, String rute});

/// Hanya layar yang sudah berfungsi yang punya tab. Tab lain ditambah di langkahnya.
List<TabJala> tabUntuk(Peran peran) => [
  if (peran == Peran.pembeli) ...const [
    (ikon: 'home', label: 'Beranda', rute: '/beranda'),
    (ikon: 'grid', label: 'Katalog', rute: '/katalog'),
    (ikon: 'spark', label: 'AI', rute: '/ai'),
    (ikon: 'clock', label: 'Pesanan', rute: '/pesanan'),
  ],
  if (peran.penjual) ...const [
    (ikon: 'home', label: 'Beranda', rute: '/toko'),
    (ikon: 'leaf', label: 'Produk', rute: '/toko/produk'),
    (ikon: 'spark', label: 'AI', rute: '/toko/listing'),
    (ikon: 'box', label: 'Pesanan', rute: '/toko/pesanan'),
  ],
  if (peran == Peran.admin) const (ikon: 'alert', label: 'Kasus', rute: '/admin'),
  const (ikon: 'user', label: 'Profil', rute: '/profil'),
];

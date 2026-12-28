/// Lima peran JALA beserta teks layar 02.
enum Peran {
  pembeli('Pembeli', 'Belanja untuk warung atau dapur', 'cart'),
  petani('Petani', 'Jual hasil panen', 'leaf'),
  nelayan('Nelayan', 'Jual hasil tangkapan', 'fish'),
  koperasi('Koperasi', 'Kelola hasil anggota binaan', 'users'),
  admin('Admin', 'Awasi harga dan transaksi', 'shield');

  const Peran(this.label, this.keterangan, this.ikon);

  final String label, keterangan, ikon;

  bool get penjual => this == petani || this == nelayan || this == koperasi;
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
  if (peran == Peran.admin) ...const [
    (ikon: 'alert', label: 'Kasus', rute: '/admin'),
    (ikon: 'shield', label: 'Moderasi', rute: '/admin/moderasi'),
    (ikon: 'spark', label: 'AI', rute: '/admin/ai'),
    (ikon: 'wallet', label: 'Transaksi', rute: '/admin/transaksi'),
  ],
  const (ikon: 'user', label: 'Profil', rute: '/profil'),
];

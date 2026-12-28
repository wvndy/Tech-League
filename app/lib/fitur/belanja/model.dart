typedef Acuan = ({int harga, String sumber, String tanggal, bool contoh});
typedef PenjualRingkas = ({int id, String nama, String peran, String lokasi});

Acuan bacaAcuan(Map<String, dynamic> j) =>
    (harga: j['harga'] as int, sumber: j['sumber'] as String, tanggal: j['tanggal'] as String, contoh: j['is_contoh'] as bool);

String _peran(Object? nilai) => switch (nilai) {
  'nelayan' => 'Nelayan',
  'koperasi' => 'Koperasi',
  _ => 'Petani',
};

class Produk {
  Produk.dariJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nama = j['nama'] as String,
      kategori = j['kategori'] as String,
      komoditas = j['komoditas'] as String?,
      satuan = j['satuan'] as String,
      harga = j['harga'] as int,
      stok = (j['stok'] as num).toDouble(),
      tersedia = j['tersedia'] as bool,
      panen = j['panen'] as String,
      layakSampai = j['layak_sampai'] as String,
      sisaHari = j['sisa_hari'] as int,
      foto = j['foto'] as String?,
      catatan = j['catatan'] as String?,
      rating = (j['rating'] as num?)?.toDouble(),
      jumlahUlasan = j['jumlah_ulasan'] as int,
      acuan = switch (j['acuan']) {
        final Map<String, dynamic> a => bacaAcuan(a),
        _ => null,
      },
      penjual = _penjual(j['penjual'] as Map<String, dynamic>);

  final int id, harga, jumlahUlasan, sisaHari;
  final String nama, kategori, satuan, panen, layakSampai;
  final String? komoditas;
  final double stok;
  final bool tersedia;
  final String? foto, catatan;
  final double? rating;
  final Acuan? acuan;
  final PenjualRingkas penjual;

  String get labelLayak => switch (sisaHari) {
    < 0 => 'Lewat masa layak',
    0 => 'Layak hari ini',
    _ => 'Layak $sisaHari hari lagi',
  };
}

PenjualRingkas _penjual(Map<String, dynamic> j) => (id: j['id'] as int, nama: j['nama'] as String, peran: _peran(j['peran']), lokasi: j['lokasi'] as String);

class ProfilPenjual {
  ProfilPenjual.dariJson(Map<String, dynamic> j)
    : data = _penjual(j['penjual'] as Map<String, dynamic>),
      rating = ((j['penjual'] as Map)['rating'] as num?)?.toDouble(),
      jumlahUlasan = (j['penjual'] as Map)['jumlah_ulasan'] as int,
      jumlahTerjual = (j['penjual'] as Map)['jumlah_terjual'] as int,
      ulasan = [
        for (final u in (j['ulasan'] as List? ?? const []).cast<Map<String, dynamic>>())
          (
            id: u['id'] as int,
            nama: u['nama'] as String,
            produk: u['produk'] as String,
            bintang: u['bintang'] as int,
            label: u['label'] as String?,
            isi: u['isi'] as String?,
          ),
      ],
      produk = daftarProduk(j['produk']);

  final List<({int id, String nama, String produk, int bintang, String? label, String? isi})> ulasan;
  final PenjualRingkas data;
  final double? rating;
  final int jumlahUlasan, jumlahTerjual;
  final List<Produk> produk;
}

List<Produk> daftarProduk(Object? json) => [for (final p in json! as List) Produk.dariJson(p as Map<String, dynamic>)];

/// [hargaSepakat] terisi jika penjual menyetujui penawaranmu.
typedef ItemKeranjang = ({Produk produk, double jumlah, int? hargaSepakat, int subtotal, String? masalah});

class Keranjang {
  const Keranjang(this.item, this.subtotal, this.hemat, [this.tujuan = const {}]);

  Keranjang.dariJson(Map<String, dynamic> j)
    : item = [
        for (final i in (j['item'] as List).cast<Map<String, dynamic>>())
          (
            produk: Produk.dariJson(i['produk'] as Map<String, dynamic>),
            jumlah: (i['jumlah'] as num).toDouble(),
            hargaSepakat: i['harga_sepakat'] as int?,
            subtotal: i['subtotal'] as int,
            masalah: i['masalah'] as String?,
          ),
      ],
      subtotal = j['subtotal'] as int,
      hemat = j['hemat'] as int,
      tujuan = const {};

  final List<ItemKeranjang> item;
  final int subtotal, hemat;

  /// Jumlah yang baru ditekan dan masih menunggu jawaban server.
  final Map<int, double> tujuan;

  double jumlah(int produkId) => tujuan[produkId] ?? item.where((i) => i.produk.id == produkId).firstOrNull?.jumlah ?? 0;

  Keranjang dengan(Map<int, double> tujuan) => Keranjang(item, subtotal, hemat, Map.of(tujuan));
}

class Alamat {
  Alamat.dariJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      nama = j['nama'] as String,
      alamat = j['alamat'] as String,
      patokan = j['patokan'] as String?,
      utama = j['utama'] as bool;

  final int id;
  final String nama, alamat;
  final String? patokan;
  final bool utama;
}

import '../belanja/model.dart';

typedef RingkasTawaran = ({String nama, String satuan, int banyak, double diminta, double stokBebas});

class Toko {
  Toko.dariJson(Map<String, dynamic> j)
    : nama = j['nama'] as String,
      pesan = [for (final p in j['pemberitahuan'] as List) ((p as Map)['judul'] as String, p['isi'] as String)],
      penawaran = switch (j['penawaran']) {
        final Map<String, dynamic> p => (
          nama: p['nama'] as String,
          satuan: p['satuan'] as String,
          banyak: p['banyak'] as int,
          diminta: (p['diminta'] as num).toDouble(),
          stokBebas: (p['stok_bebas'] as num).toDouble(),
        ),
        _ => null,
      },
      kirim = daftarKiriman(j['kirim']),
      produk = daftarProduk(j['produk']),
      cair = (j['uang'] as Map)['cair'] as int,
      ditahan = (j['uang'] as Map)['ditahan'] as int;

  final String nama;

  /// Judul dan isi pesan dari admin.
  final List<(String, String)> pesan;
  final RingkasTawaran? penawaran;
  final List<Kiriman> kirim;
  final List<Produk> produk;
  final int cair, ditahan;
}

typedef BarangKiriman = ({String nama, double jumlah, String satuan, int subtotal, String kategori, String? foto});

/// Bagian penjual ini dari satu pesanan.
class Kiriman {
  Kiriman.dariJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      pesananId = j['pesanan_id'] as int?,
      kode = j['kode'] as String,
      status = j['status'] as String,
      selesai = j['selesai'] as bool,
      pembeli = j['pembeli'] as String,
      kirim = j['kirim'] as String,
      alamat = j['alamat'] as String?,
      dibayarPada = j['dibayar_pada'] as String?,
      dikirimPada = j['dikirim_pada'] as String?,
      tibaPada = j['tiba_pada'] as String?,
      item = [
        for (final i in (j['item'] as List).cast<Map<String, dynamic>>())
          (
            nama: i['nama'] as String,
            jumlah: (i['jumlah'] as num).toDouble(),
            satuan: i['satuan'] as String,
            subtotal: i['subtotal'] as int,
            kategori: i['kategori'] as String,
            foto: i['foto'] as String?,
          ),
      ],
      total = j['total'] as int;

  final int? pesananId;
  final int id, total;
  final String kode, status, pembeli, kirim;
  final bool selesai;
  final String? alamat, dibayarPada, dikirimPada, tibaPada;
  final List<BarangKiriman> item;

  bool get perluBerangkat => status == 'menunggu';
  bool get diJalan => status == 'dikirim';
}

List<Kiriman> daftarKiriman(Object? json) => [for (final k in json! as List) Kiriman.dariJson(k as Map<String, dynamic>)];

/// [status]: menunggu, balik, sepakat, tolak, atau kedaluwarsa.
typedef TawaranMasuk = ({int id, String pembeli, double jumlah, int harga, int? hargaBalik, int kaliBelanja, double? rating, String status});

/// Penawaran dikelompokkan per produk, karena stoknya dibagi.
class TawaranProduk {
  TawaranProduk.dariJson(Map<String, dynamic> j)
    : produk = Produk.dariJson(j['produk'] as Map<String, dynamic>),
      stokBebas = (j['stok_bebas'] as num).toDouble(),
      diminta = (j['diminta'] as num).toDouble(),
      daftar = [
        for (final t in (j['daftar'] as List).cast<Map<String, dynamic>>())
          (
            id: t['id'] as int,
            pembeli: t['pembeli'] as String,
            jumlah: (t['jumlah'] as num).toDouble(),
            harga: t['harga'] as int,
            hargaBalik: t['harga_balik'] as int?,
            kaliBelanja: t['kali_belanja'] as int,
            rating: (t['rating'] as num?)?.toDouble(),
            status: t['status'] as String,
          ),
      ];

  final Produk produk;
  final double stokBebas, diminta;
  final List<TawaranMasuk> daftar;

  bool get adaYangMenunggu => daftar.any((t) => t.status == 'menunggu');
}

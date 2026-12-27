enum StatusPesanan { menungguPembayaran, dibayar, diproses, dikirim, tiba, selesai, dibatalkan, dikembalikan }

const _kode = {
  'menunggu_pembayaran': StatusPesanan.menungguPembayaran,
  'dibayar': StatusPesanan.dibayar,
  'diproses': StatusPesanan.diproses,
  'dikirim': StatusPesanan.dikirim,
  'tiba': StatusPesanan.tiba,
  'selesai': StatusPesanan.selesai,
  'dibatalkan': StatusPesanan.dibatalkan,
  'dikembalikan': StatusPesanan.dikembalikan,
};

typedef ItemPesanan = ({String nama, String satuan, double jumlah, int subtotal, String kategori, String? foto});
typedef Pengiriman = ({String penjual, String? resi, String? dikirim, String? tiba});
typedef MetodeBayar = ({String kode, String nama, String keterangan});
typedef PilihanWaktu = ({String tanggal, String slot, String label});
typedef PilihanKurir = ({String kode, String nama, String keterangan, int ongkir, bool bisa});

List<T> _daftar<T>(Object? json, T Function(Map<String, dynamic>) baca) => [for (final j in json! as List) baca(j as Map<String, dynamic>)];

ItemPesanan _item(Map<String, dynamic> i) => (
  nama: i['nama'] as String,
  satuan: i['satuan'] as String,
  jumlah: (i['jumlah'] as num).toDouble(),
  subtotal: i['subtotal'] as int,
  kategori: i['kategori'] as String? ?? '',
  foto: i['foto'] as String?,
);

/// "Jumat 1 Jan, 07.00 sampai 09.00" menjadi hari dan jamnya.
(String, String) pisahWaktu(String label) {
  final [hari, jam] = label.split(', ');
  return (hari, 'Pukul $jam');
}

/// Semua angka dihitung server. Aplikasi hanya menampilkannya.
class Pesanan {
  Pesanan.dariJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      kode = j['kode'] as String,
      kodeStatus = j['status'] as String,
      status = _kode[j['status']]!,
      label = j['label'] as String,
      dibuat = j['dibuat'] as String,
      tiba = j['tiba'] as String,
      kurir = j['kurir'] as String,
      item = _daftar(j['item'], _item),
      ongkir = j['ongkir'] as int,
      biayaLayanan = j['biaya_layanan'] as int,
      total = j['total'] as int,
      alamat = j['alamat'] as String?,
      metode = j['metode'] as String?,
      bayarSebelum = j['bayar_sebelum'] as String?,
      dibayarPada = j['dibayar_pada'] as String?,
      selesaiPada = j['selesai_pada'] as String?,
      dilaporkan = j['dilaporkan'] as bool,
      pengiriman = _daftar(
        j['pengiriman'],
        (p) => (penjual: p['penjual'] as String, resi: p['resi'] as String?, dikirim: p['dikirim_pada'] as String?, tiba: p['tiba_pada'] as String?),
      ),
      pilihanBayar = _daftar(j['pilihan_bayar'], (m) => (kode: m['kode'] as String, nama: m['nama'] as String, keterangan: m['keterangan'] as String));

  final int id, ongkir, biayaLayanan, total;
  final String kode, kodeStatus, label, dibuat, tiba, kurir;
  final StatusPesanan status;

  /// Pembeli sudah melaporkan masalah. Admin yang memutuskan dananya.
  final bool dilaporkan;
  final List<ItemPesanan> item;
  final String? alamat, metode, bayarSebelum, dibayarPada, selesaiPada;
  final List<Pengiriman> pengiriman;
  final List<MetodeBayar> pilihanBayar;

  String get namaBarang => item.map((i) => i.nama).toSet().join(', ');

  /// Barang sudah di tangan pembeli dan belum ada keputusan.
  bool get bisaDiperiksa => status == StatusPesanan.tiba && !dilaporkan;
  bool get ditinjau => status == StatusPesanan.tiba && dilaporkan;
  bool get diantar => const {StatusPesanan.dibayar, StatusPesanan.diproses, StatusPesanan.dikirim}.contains(status);
}

class Checkout {
  Checkout.dariJson(Map<String, dynamic> j)
    : tanggal = j['tanggal'] as String,
      slot = j['slot'] as String,
      kurir = j['kurir'] as String,
      waktu = j['waktu'] as String,
      item = _daftar(j['item'], _item),
      ongkir = j['ongkir'] as int,
      biayaLayanan = j['biaya_layanan'] as int,
      hemat = j['hemat'] as int,
      total = j['total'] as int,
      pilihanWaktu = _daftar(j['pilihan_waktu'], (w) => (tanggal: w['tanggal'] as String, slot: w['slot'] as String, label: w['label'] as String)),
      pilihanKurir = _daftar(
        j['pilihan_kurir'],
        (k) =>
            (kode: k['kode'] as String, nama: k['nama'] as String, keterangan: k['keterangan'] as String, ongkir: k['ongkir'] as int, bisa: k['bisa'] as bool),
      );

  final String tanggal, slot, kurir, waktu;
  final List<ItemPesanan> item;
  final int ongkir, biayaLayanan, hemat, total;
  final List<PilihanWaktu> pilihanWaktu;
  final List<PilihanKurir> pilihanKurir;
}

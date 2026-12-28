import '../belanja/model.dart';

enum StatusRun { berjalan, butuhJawaban, menungguPersetujuan, disetujui, ditolak, gagal }

/// Satu tool yang benar-benar dijalankan server.
typedef Langkah = ({int id, String tool, String judul, String? ringkasan, String status});
typedef TanyaJawab = ({String teks, String jawaban, int setelah});
typedef Pertanyaan = ({String teks, List<String> pilihan});
typedef ItemDraf = ({Produk produk, double jumlah, int harga, int subtotal});
typedef PesananDraf = ({int id, String kode, String status, String bayarSebelum});

List<T> _daftar<T>(Object? json, T Function(Map<String, dynamic>) baca) => [for (final j in json! as List) baca(j as Map<String, dynamic>)];

class RunAgen {
  RunAgen.dariJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      status = switch (j['status']) {
        'berjalan' => StatusRun.berjalan,
        'butuh_jawaban' => StatusRun.butuhJawaban,
        'menunggu_persetujuan' => StatusRun.menungguPersetujuan,
        'disetujui' => StatusRun.disetujui,
        'ditolak' => StatusRun.ditolak,
        _ => StatusRun.gagal,
      },
      masukan = j['masukan'] as String,
      langkah = _daftar(
        j['langkah'],
        (l) =>
            (id: l['id'] as int, tool: l['tool'] as String, judul: l['judul'] as String, ringkasan: l['ringkasan'] as String?, status: l['status'] as String),
      ),
      riwayat = _daftar(j['riwayat'], (r) => (teks: r['teks'] as String, jawaban: r['jawaban'] as String, setelah: r['setelah'] as int)),
      pertanyaan = _daftar(j['pertanyaan'], (t) => (teks: t['teks'] as String, pilihan: [...(t['pilihan'] as List).cast<String>()])),
      alasanGagal = j['alasan_gagal'] as String?,
      produkId = j['produk_id'] as int?,
      temuan = daftarProduk(j['temuan'] ?? const []),
      jawaban = switch (j['jawaban']) {
        final Map<String, dynamic> d => Rekomendasi.dariJson(d),
        _ => null,
      },
      listing = switch (j['listing']) {
        final Map<String, dynamic> d => DrafListing.dariJson(d),
        _ => null,
      },
      draf = switch (j['draf']) {
        final Map<String, dynamic> d => Draf.dariJson(d),
        _ => null,
      };

  final String id, masukan;
  final StatusRun status;
  final List<Langkah> langkah;
  final List<TanyaJawab> riwayat;
  final List<Pertanyaan> pertanyaan;
  final String? alasanGagal;
  final Draf? draf;

  /// Barang yang ditemukan agen belanja, ditampilkan sebagai daftar bertombol keranjang.
  final List<Produk> temuan;

  /// Hanya untuk agen penawaran: produk yang dinilai dan rekomendasi jawabannya.
  final int? produkId;
  final Rekomendasi? jawaban;

  /// Hanya untuk agen listing.
  final DrafListing? listing;
}

/// Draf listing. Produk baru tersimpan setelah penjual menerbitkannya.
class DrafListing {
  DrafListing.dariJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      nama = j['komoditas'] as String,
      asalUsul = j['asal_usul'] as String,
      penyimpanan = j['penyimpanan'] as String,
      stok = (j['stok'] as num).toDouble(),
      hariLayak = j['hari_layak'] as int,
      harga = j['harga'] as int,
      saran = j['harga_saran'] as int,
      min = j['harga_min'] as int,
      maks = j['harga_maks'] as int,
      hasil = j['hasil'] as int,
      acuan = bacaAcuan(j['acuan'] as Map<String, dynamic>);

  final String id, nama, asalUsul, penyimpanan;
  final double stok;
  final int hariLayak, harga, saran, min, maks, hasil;
  final Acuan acuan;
}

typedef JawabanTawar = ({String keputusan, int? hargaBalik, String? alasan});

/// Rekomendasi jawaban penawaran. Belum terkirim sampai penjual menyetujui.
class Rekomendasi {
  Rekomendasi.dariJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      item = {
        for (final i in (j['item'] as List).cast<Map<String, dynamic>>())
          i['penawaran_id'] as int: (keputusan: i['keputusan'] as String, hargaBalik: i['harga_balik'] as int?, alasan: i['alasan'] as String?),
      },
      stok = (j['stok'] as num).toDouble(),
      terpakai = (j['terpakai'] as num).toDouble(),
      sisa = (j['sisa'] as num).toDouble(),
      hasil = j['hasil'] as int;

  final String id;

  /// Kunci: id penawaran.
  final Map<int, JawabanTawar> item;
  final double stok, terpakai, sisa;
  final int hasil;
}

/// Semua angka dihitung server. Aplikasi hanya menampilkannya.
class Draf {
  Draf.dariJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      waktu = j['waktu'] as String,
      kurir = (j['kurir'] as Map)['nama'] as String,
      keteranganKurir = (j['kurir'] as Map)['keterangan'] as String,
      item = _daftar(
        j['item'],
        (i) => (
          produk: Produk.dariJson(i['produk'] as Map<String, dynamic>),
          jumlah: (i['jumlah'] as num).toDouble(),
          harga: i['harga'] as int,
          subtotal: i['subtotal'] as int,
        ),
      ),
      subtotal = j['subtotal'] as int,
      ongkir = j['ongkir'] as int,
      biayaLayanan = j['biaya_layanan'] as int,
      hemat = j['hemat'] as int,
      total = j['total'] as int,
      pilihanWaktu = [...(j['pilihan_waktu'] as List).cast<String>()],
      pesanan = switch (j['pesanan']) {
        final Map<String, dynamic> p => (
          id: p['id'] as int,
          kode: p['kode'] as String,
          status: p['status'] as String,
          bayarSebelum: p['bayar_sebelum'] as String,
        ),
        _ => null,
      };

  final String id, waktu, kurir, keteranganKurir;
  final List<ItemDraf> item;
  final int subtotal, ongkir, biayaLayanan, hemat, total;
  final List<String> pilihanWaktu;
  final PesananDraf? pesanan;

  Map<PenjualRingkas, List<ItemDraf>> get perPenjual {
    final hasil = <PenjualRingkas, List<ItemDraf>>{};
    for (final i in item) {
      hasil.putIfAbsent(i.produk.penjual, () => []).add(i);
    }
    return hasil;
  }
}

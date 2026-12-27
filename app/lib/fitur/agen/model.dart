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

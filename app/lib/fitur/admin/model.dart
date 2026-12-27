import '../agen/model.dart';
import '../belanja/model.dart';

/// Judul, keterangan, dan tingkat risiko dari server. Hanya [alasan] yang ditulis agen.
typedef Usulan = ({String id, String judul, String keterangan, String alasan, bool berisiko});
typedef Pemeriksaan = ({int produk, int pesanan, String jam});
typedef Platform = ({int diBawahAcuan, int danaDitahan, int bersengketa, int penjualAktif});
typedef TindakanKasus = ({String judul, String ringkasan, List<Usulan> usulan});
typedef Catatan = ({int id, String teks, String pelaku, String jam});

List<T> _daftar<T>(Object? json, T Function(Map<String, dynamic>) baca) => [for (final j in json! as List) baca(j as Map<String, dynamic>)];

Usulan _usulan(Map<String, dynamic> j) =>
    (id: j['id'] as String, judul: j['judul'] as String, keterangan: j['keterangan'] as String, alasan: j['alasan'] as String, berisiko: j['berisiko'] as bool);

class Kasus {
  Kasus.dariJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      jenis = j['jenis'] as String,
      judul = j['judul'] as String,
      ringkasan = j['ringkasan'] as String,
      tinggi = j['tingkat'] == 'tinggi',
      terbuka = j['terbuka'] as bool,
      arahan = j['arahan'] as String?,
      produk = switch (j['produk']) {
        final Map<String, dynamic> p => Produk.dariJson(p),
        _ => null,
      };

  final int id;
  final String jenis, judul, ringkasan;
  final bool tinggi, terbuka;

  /// Keputusan admin, kosong selama kasusnya terbuka.
  final String? arahan;

  /// Hanya untuk kasus harga.
  final Produk? produk;

  bool get sengketa => jenis == 'sengketa';
}

class DetailKasus {
  DetailKasus.dariJson(Map<String, dynamic> j, {this.galatAgen})
    : kasus = Kasus.dariJson(j),
      bukti = [for (final b in j['bukti'] as List) ((b as List)[0] as String, b[1] as String)],
      foto = j['foto'] as String?,
      dana = j['dana'] as int?,
      run = switch (j['run']) {
        final Map<String, dynamic> r => RunAgen.dariJson(r),
        _ => null,
      },
      ketidakpastian = j['ketidakpastian'] as String?,
      usulan = _daftar(j['usulan'], _usulan),
      bisaDitindak = j['bisa_ditindak'] as bool;

  final Kasus kasus;
  final List<(String, String)> bukti;
  final String? foto, ketidakpastian;
  final int? dana;
  final RunAgen? run;
  final List<Usulan> usulan;
  final bool bisaDitindak;

  /// Agen tidak bisa dimulai, misalnya karena batas hariannya habis.
  final String? galatAgen;

  bool get agenBekerja => run?.status == StatusRun.berjalan;
}

class RingkasanAdmin {
  RingkasanAdmin.dariJson(Map<String, dynamic> j)
    : baru = _daftar(j['baru'], Kasus.dariJson),
      diarahkan = _daftar(j['diarahkan'], Kasus.dariJson),
      tindakan = j['tindakan'] as int,
      pemeriksaan = switch (j['pemeriksaan']) {
        final Map<String, dynamic> p => (produk: p['produk'] as int, pesanan: p['pesanan'] as int, jam: p['jam'] as String),
        _ => null,
      },
      platform = switch (j['platform'] as Map<String, dynamic>) {
        final p => (
          diBawahAcuan: p['di_bawah_acuan'] as int,
          danaDitahan: p['dana_ditahan'] as int,
          bersengketa: p['bersengketa'] as int,
          penjualAktif: p['penjual_aktif'] as int,
        ),
      };

  final List<Kasus> baru, diarahkan;
  final int tindakan;
  final Pemeriksaan? pemeriksaan;
  final Platform platform;
}

List<TindakanKasus> bacaTindakan(Object? json) => _daftar(json, (j) {
  final k = j['kasus'] as Map<String, dynamic>;
  return (judul: k['judul'] as String, ringkasan: k['ringkasan'] as String, usulan: _daftar(j['tindakan'], _usulan));
});

class AuditLog {
  AuditLog.dariJson(Map<String, dynamic> j)
    : tanggal = j['tanggal'] as String,
      catatan = _daftar(j['data'], (c) => (id: c['id'] as int, teks: c['teks'] as String, pelaku: c['pelaku'] as String, jam: c['jam'] as String));

  final String tanggal;
  final List<Catatan> catatan;
}

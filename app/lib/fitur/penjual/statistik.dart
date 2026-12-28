import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/batang.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../belanja/produk_ui.dart';

typedef Statistik = ({
  String bulan,
  String bulanLalu,
  int total,
  int lalu,
  List<({String label, int nilai})> harian,
  double kg,
  int pesanan,
  double? rating,
  double? diBawahAcuan,
  String? ramai,
});

final statistikProvider = FutureProvider.autoDispose<Statistik>((ref) async {
  if (ref.watch(sesiProvider) == null) return Completer<Statistik>().future;
  final j = await ref.read(apiProvider).ambil('/penjual/statistik');
  return (
    bulan: j['bulan'] as String,
    bulanLalu: j['bulan_lalu'] as String,
    total: j['total'] as int,
    lalu: j['lalu'] as int,
    harian: [for (final h in j['harian'] as List) (label: (h as Map)['label'] as String, nilai: h['nilai'] as int)],
    kg: (j['kg'] as num).toDouble(),
    pesanan: j['pesanan'] as int,
    rating: (j['rating'] as num?)?.toDouble(),
    diBawahAcuan: (j['di_bawah_acuan'] as num?)?.toDouble(),
    ramai: j['ramai'] as String?,
  );
});

/// Perbandingan hanya disebut kalau bulan lalu memang ada penjualan.
String bandingBulan(int total, int lalu, String bulanLalu) {
  if (lalu == 0) return 'Dari pesanan yang sudah selesai';
  final persen = ((total - lalu) * 100 / lalu).round();
  if (persen == 0) return 'Sama dengan $bulanLalu';
  return '${persen > 0 ? 'Naik' : 'Turun'} ${persen.abs()}% dari $bulanLalu';
}

/// Layar 43.
class LayarStatistik extends ConsumerWidget {
  const LayarStatistik({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final data = ref.watch(statistikProvider);
    final s = data.value;
    return Halaman(
      judul: s == null ? 'Statistik' : 'Statistik ${s.bulan}',
      onSegarkan: () => ref.refresh(statistikProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(statistikProvider),
        tinggi: const [80, 150, 120],
        isi: (s) => [
          const SizedBox(height: 8),
          Text(rupiah(s.total), style: Teks.lt),
          Text(bandingBulan(s.total, s.lalu, s.bulanLalu), style: Teks.sub.copyWith(color: w.tinta2)),
          Batang(s.harian),
          Fakta([
            ('${angka(s.kg)} kg', 'Terjual bulan ini'),
            ('${s.pesanan}', 'Pesanan selesai'),
            s.rating == null ? ('Baru', 'Belum ada ulasan') : ('${angka(s.rating!)} dari 5', 'Penilaian'),
            s.diBawahAcuan == null
                ? ('Belum ada', 'Selisih dengan acuan')
                : ('${angka(s.diBawahAcuan!.abs())}%', 'Rata-rata di ${s.diBawahAcuan! < 0 ? 'atas' : 'bawah'} acuan'),
          ]),
          if (s.ramai case final ramai?) Grup(anak: [Baris(ikon: 'clock', judul: 'Paling ramai', keterangan: 'Pukul $ramai')]),
        ],
      ),
    );
  }
}

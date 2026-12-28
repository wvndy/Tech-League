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
import '../notifikasi/kepala_peran.dart';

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
class BandingBulan extends StatelessWidget {
  const BandingBulan(this.total, this.lalu, this.bulanLalu, {super.key});

  final int total, lalu;
  final String bulanLalu;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final redup = Teks.sub.copyWith(color: w.tinta2);
    if (lalu == 0) return Text('Dari pesanan yang sudah selesai', style: redup);
    final persen = ((total - lalu) * 100 / lalu).round();
    if (persen == 0) return Text('Sama dengan $bulanLalu', style: redup);
    return Text.rich(
      TextSpan(
        style: redup,
        children: [
          TextSpan(text: '${persen > 0 ? 'Naik' : 'Turun'} ${persen.abs()}%', style: TextStyle(color: persen > 0 ? w.hijau : w.merah)),
          TextSpan(text: ' dari $bulanLalu'),
        ],
      ),
    );
  }
}

/// Layar 43.
class LayarStatistik extends ConsumerWidget {
  const LayarStatistik({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(statistikProvider);
    final s = data.value;
    return Halaman(
      judul: s == null ? 'Penjualan' : 'Penjualan ${s.bulan}',
      aksi: const KepalaPeran(),
      onSegarkan: () => ref.refresh(statistikProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(statistikProvider),
        tinggi: const [80, 150, 120],
        isi: (s) => [
          const SizedBox(height: 8),
          Text(rupiah(s.total), style: Teks.lt),
          BandingBulan(s.total, s.lalu, s.bulanLalu),
          Batang(s.harian),
          Fakta([
            ('${angka(s.kg)} kg', 'Terjual'),
            ('${s.pesanan}', 'Pesanan selesai'),
            s.rating == null ? ('Baru', 'Belum ada ulasan') : ('${angka(s.rating!)} dari 5', 'Rating'),
            s.diBawahAcuan == null
                ? ('Belum ada', 'Selisih dengan acuan')
                : ('${angka(s.diBawahAcuan!.abs())}%', 'Rata-rata di ${s.diBawahAcuan! < 0 ? 'atas' : 'bawah'} acuan'),
          ]),
          if (s.ramai case final ramai?) Petunjuk('clock', 'Pembeli paling ramai pukul $ramai.'),
        ],
      ),
    );
  }
}

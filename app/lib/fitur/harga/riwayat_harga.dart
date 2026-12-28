import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'grafik.dart';

typedef RiwayatHarga = ({
  List<String> pilihan,
  String? komoditas,
  int? harga,
  int? acuan,
  String? sumber,
  List<({String tanggal, int harga})> riwayat,
  bool diingatkan,
});

/// Kunci kosong berarti komoditas pertama yang punya harga asli.
final riwayatHargaProvider = FutureProvider.autoDispose.family<RiwayatHarga, String>((ref, komoditas) async {
  if (ref.watch(sesiProvider) == null) return Completer<RiwayatHarga>().future;
  final j = await ref.read(apiProvider).ambil('/harga/riwayat', {if (komoditas.isNotEmpty) 'komoditas': komoditas});
  return (
    pilihan: [for (final p in j['pilihan'] as List) p as String],
    komoditas: j['komoditas'] as String?,
    harga: j['harga'] as int?,
    acuan: j['acuan'] as int?,
    sumber: j['sumber'] as String?,
    riwayat: [for (final h in j['riwayat'] as List) (tanggal: (h as Map)['tanggal'] as String, harga: h['harga'] as int)],
    diingatkan: j['diingatkan'] as bool,
  );
});

/// Layar 30. Semua angka dari harga acuan asli dan listing yang sedang dijual.
class LayarRiwayatHarga extends ConsumerStatefulWidget {
  const LayarRiwayatHarga({super.key, this.komoditas = ''});

  final String komoditas;

  @override
  ConsumerState<LayarRiwayatHarga> createState() => _LayarRiwayatHargaState();
}

class _LayarRiwayatHargaState extends ConsumerState<LayarRiwayatHarga> {
  late String _pilih = widget.komoditas;
  bool _mengirim = false;

  Future<void> _ingatkan(RiwayatHarga r) async {
    setState(() => _mengirim = true);
    try {
      await ref.read(apiProvider).kirim('/harga/pengingat', {'komoditas': r.komoditas, 'nyala': !r.diingatkan});
      if (mounted) tampilkanPesan(context, r.diingatkan ? 'Pengingat dimatikan' : 'Kami kabari saat harganya turun');
      ref.invalidate(riwayatHargaProvider(_pilih));
    } on GalatApi catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  String _banding(int harga, int acuan) {
    final persen = ((acuan - harga).abs() * 100 / acuan).round();
    if (persen == 0) return 'Sama dengan acuan';
    return '$persen% di ${harga < acuan ? 'bawah' : 'atas'} acuan';
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final sumber = riwayatHargaProvider(_pilih);
    final data = ref.watch(sumber);
    final r = data.value;
    final redup = Teks.sub.copyWith(color: w.tinta2);
    return Halaman(
      judul: 'Riwayat harga',
      aksi: const TombolKeranjang(),
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      dok: [
        if (r != null && r.komoditas != null && (r.harga != null || r.diingatkan))
          Tombol(
            r.diingatkan ? 'Pengingat aktif' : 'Kabari saat turun 5%',
            gaya: r.diingatkan ? GayaTombol.kedua : GayaTombol.utama,
            kaca: true,
            memuat: _mengirim,
            onTap: () => _ingatkan(r),
          ),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(sumber),
        tinggi: const [64, 200],
        isi: (r) {
          if (r.komoditas == null) {
            return const [Keadaan(ikon: 'chart', judul: 'Belum ada riwayat', keterangan: 'Harga acuan diambil tiap pagi dan siang.')];
          }
          final nilai = [for (final h in r.riwayat) h.harga];
          return [
            if (r.pilihan.length > 1)
              Keping<String>(pilihan: {for (final k in r.pilihan) k: k}, terpilih: r.komoditas!, onPilih: (v) => setState(() => _pilih = v)),
            const SizedBox(height: 18),
            if (r.harga case final harga?) ...[
              Text.rich(TextSpan(children: [TextSpan(text: rupiah(harga), style: Teks.lt), TextSpan(text: ' /kg', style: redup)])),
              if (r.acuan case final acuan?) Text(_banding(harga, acuan), style: redup),
            ] else
              Text('Belum ada yang menjual ${r.komoditas!.toLowerCase()} di JALA', style: redup),
            const SizedBox(height: 16),
            if (nilai.isEmpty)
              Text('Belum ada harga acuan dalam 14 hari terakhir', style: redup)
            else ...[
              Wrap(
                spacing: 16,
                children: [
                  if (r.acuan case final acuan?) _Legenda(w.utama, 'Acuan ${rupiah(acuan)}'),
                  if (r.harga case final harga?) _Legenda(w.tinta, 'Termurah di JALA ${rupiah(harga)}'),
                ],
              ),
              GrafikHarga(nilai, patokan: r.harga),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text(r.riwayat.first.tanggal, style: redup), Text(r.riwayat.last.tanggal, style: redup)],
              ),
              Fakta([
                (rupiah(nilai.reduce((a, b) => a < b ? a : b)), 'Acuan terendah 14 hari'),
                (rupiah(nilai.reduce((a, b) => a > b ? a : b)), 'Acuan tertinggi 14 hari'),
              ]),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Sumber: ${r.sumber}', style: Teks.foot.copyWith(color: w.tinta2)),
              ),
            ],
          ];
        },
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda(this.warna, this.teks);

  final Color warna;
  final String teks;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      Container(width: 14, height: 2, color: warna),
      Text(teks, style: Teks.foot.copyWith(color: context.w.tinta2)),
    ],
  );
}

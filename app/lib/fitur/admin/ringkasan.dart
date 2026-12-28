import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/batang.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import '../penjual/statistik.dart';
import 'kasus.dart';

/// Layar admin 59, 60, dan 62. Semua angka datang dari server apa adanya.
Future<Map<String, dynamic>> _ambil(Ref ref, String path) async {
  if (ref.watch(sesiProvider) == null) return Completer<Map<String, dynamic>>().future;
  return ref.read(apiProvider).ambil(path);
}

final transaksiProvider = FutureProvider.autoDispose((ref) => _ambil(ref, '/admin/transaksi'));
final hargaAcuanProvider = FutureProvider.autoDispose((ref) => _ambil(ref, '/admin/harga'));
final laporanProvider = FutureProvider.autoDispose((ref) => _ambil(ref, '/admin/laporan'));

List<Map<String, dynamic>> _daftar(Object? d) => (d as List).cast<Map<String, dynamic>>();

class LayarTransaksi extends ConsumerWidget {
  const LayarTransaksi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final data = ref.watch(transaksiProvider);
    return Halaman(
      judul: 'Transaksi',
      akar: true,
      tab: '/admin/transaksi',
      aksi: const TombolTindakan(),
      onSegarkan: () => ref.refresh(transaksiProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(transaksiProvider),
        tinggi: const [90, 260],
        isi: (j) => [
          const SizedBox(height: 8),
          Text('Ditahan di escrow, simulasi', style: Teks.sub.copyWith(color: w.tinta2)),
          Text(rupiah(j['ditahan'] as int), style: Teks.lt),
          Text('${j['menunggu']} pesanan menunggu konfirmasi', style: Teks.sub.copyWith(color: w.tinta2)),
          Fakta([
            (rupiah(j['cair_minggu'] as int), 'Cair minggu ini'),
            (rupiah(j['dikembalikan'] as int), 'Dikembalikan'),
          ]),
          JudulBagian('Terbaru', tautan: 'Audit log', onTap: () => context.push('/admin/audit')),
          if (_daftar(j['terbaru']).isEmpty)
            const Keadaan(ikon: 'wallet', judul: 'Belum ada transaksi', keterangan: 'Pesanan yang sudah dibayar muncul di sini.')
          else
            Grup(
              anak: [
                for (final t in _daftar(j['terbaru']))
                  Baris(
                    judul: t['kode'] as String,
                    keterangan: t['keterangan'] as String,
                    kanan: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(rupiah(t['total'] as int), style: Teks.sub.copyWith(fontWeight: FontWeight.w600)),
                        Label(
                          t['status'] as String,
                          gaya: switch (t['status']) {
                            'Sengketa' || 'Tertahan' => GayaLabel.merah,
                            'Ditahan' => GayaLabel.utama,
                            _ => GayaLabel.redup,
                          },
                        ),
                      ],
                    ),
                    // Hanya pesanan yang dilaporkan punya kasus untuk dibuka.
                    onTap: t['kasus_id'] == null ? null : () => context.push('/admin/kasus/${t['kasus_id']}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Wilayah angkanya, ditambah tanggal kalau beda dengan tanggal di bawah judul.
String? _asal(Map<String, dynamic> h, String terbaru) {
  final wilayah = h['wilayah'] as String?;
  final bagian = [
    if (wilayah != null && wilayah.isNotEmpty) '${wilayah[0].toUpperCase()}${wilayah.substring(1)}',
    if (!terbaru.startsWith(h['tanggal'] as String)) 'per ${h['tanggal']}',
  ];
  return bagian.isEmpty ? null : bagian.join(', ');
}

class LayarHargaAcuan extends ConsumerStatefulWidget {
  const LayarHargaAcuan({super.key});

  @override
  ConsumerState<LayarHargaAcuan> createState() => _LayarHargaAcuanState();
}

class _LayarHargaAcuanState extends ConsumerState<LayarHargaAcuan> {
  bool _mengambil = false;

  Future<void> _perbarui() async {
    setState(() => _mengambil = true);
    var pesan = 'Harga acuan diperbarui';
    try {
      await ref.read(apiProvider).kirim('/admin/harga/perbarui', {});
      ref.invalidate(hargaAcuanProvider);
    } on GalatApi catch (e) {
      pesan = e.pesan;
    }
    if (!mounted) return;
    setState(() => _mengambil = false);
    tampilkanPesan(context, pesan);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(hargaAcuanProvider);
    return Halaman(
      judul: 'Harga acuan',
      aksi: const TombolTindakan(),
      keterangan: data.value?['tanggal'] == null ? null : '${data.value!['sumber']}, per ${data.value!['tanggal']}',
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(hargaAcuanProvider),
        tinggi: const [320],
        isi: (j) => [
          if (_daftar(j['data']).isEmpty)
            const Keadaan(ikon: 'chart', judul: 'Belum ada harga', keterangan: 'Ketuk Perbarui sekarang untuk mengambilnya.')
          else
            Grup(
              anak: [
                for (final h in _daftar(j['data']))
                  Baris(
                    judul: h['komoditas'] as String,
                    keterangan: _asal(h, j['tanggal'] as String),
                    kanan: Text('${rupiah(h['harga'] as int)}/${h['satuan']}', style: Teks.hl),
                  ),
              ],
            ),
          const SizedBox(height: 14),
          Tombol('Perbarui sekarang', ikon: 'refresh', gaya: GayaTombol.kedua, memuat: _mengambil, onTap: _perbarui),
          const Petunjuk('lock', 'Penjual dan admin tidak bisa mengubah harga acuan.'),
        ],
      ),
    );
  }
}

class LayarLaporanAdmin extends ConsumerWidget {
  const LayarLaporanAdmin({super.key});

  Future<void> _salin(BuildContext context, String csv) async {
    await Clipboard.setData(ClipboardData(text: csv));
    if (context.mounted) tampilkanPesan(context, 'Laporan disalin, tempel di spreadsheet');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(laporanProvider);
    final j = data.value;
    return Halaman(
      judul: j == null ? 'Laporan' : 'Laporan ${j['bulan']}',
      aksi: const TombolTindakan(),
      onSegarkan: () => ref.refresh(laporanProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(laporanProvider),
        tinggi: const [90, 150, 120],
        isi: (j) => [
          const SizedBox(height: 8),
          Text(rupiah(j['total'] as int), style: Teks.lt),
          BandingBulan(j['total'] as int, j['lalu'] as int, j['bulan_lalu'] as String),
          Batang([for (final b in _daftar(j['bulanan'])) (label: b['label'] as String, nilai: b['nilai'] as int)]),
          Fakta([
            ('${j['penjual_aktif']}', 'Penjual aktif'),
            (rupiah(j['dihemat'] as int), 'Dihemat pembeli'),
            (j['di_bawah_acuan'] == null ? 'Belum ada' : '${angka((j['di_bawah_acuan'] as num).toDouble())}%', 'Rata-rata di bawah acuan'),
            (j['sengketa'] == null ? 'Belum ada' : '${angka((j['sengketa'] as num).toDouble())}%', 'Pesanan bersengketa'),
          ]),
          const SizedBox(height: 16),
          Tombol('Salin laporan (CSV)', gaya: GayaTombol.kedua, onTap: () => _salin(context, j['csv'] as String)),
        ],
      ),
    );
  }
}

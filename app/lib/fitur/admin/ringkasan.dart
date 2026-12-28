import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

/// Layar admin 59, 60, dan 62. Semua angka datang dari server apa adanya.
Future<Map<String, dynamic>> _ambil(Ref ref, String path) async {
  if (ref.watch(sesiProvider) == null) return Completer<Map<String, dynamic>>().future;
  return ref.read(apiProvider).ambil(path);
}

final transaksiProvider = FutureProvider.autoDispose((ref) => _ambil(ref, '/admin/transaksi'));
final hargaAcuanProvider = FutureProvider.autoDispose((ref) => _ambil(ref, '/admin/harga'));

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
      onSegarkan: () => ref.refresh(transaksiProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(transaksiProvider),
        tinggi: const [90, 260],
        isi: (j) => [
          const SizedBox(height: 8),
          Text(rupiah(j['ditahan'] as int), style: Teks.lt),
          Text('Sedang ditahan. Pembayaran masih simulasi.', style: Teks.sub.copyWith(color: w.tinta2)),
          Fakta([
            ('${j['menunggu']}', 'Menunggu konfirmasi'),
            (rupiah(j['cair_minggu'] as int), 'Cair minggu ini'),
            (rupiah(j['dikembalikan'] as int), 'Dikembalikan'),
          ]),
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
                        Text(
                          t['status'] as String,
                          style: Teks.foot.copyWith(color: t['status'] == 'Sengketa' || t['status'] == 'Tertahan' ? w.merah : w.tinta2),
                        ),
                      ],
                    ),
                    // Hanya pesanan yang dilaporkan punya kasus untuk dibuka.
                    onTap: t['kasus_id'] == null ? null : () => context.push('/admin/kasus/${t['kasus_id']}'),
                  ),
              ],
            ),
          Grup(anak: [Baris(ikon: 'doc', judul: 'Audit log', onTap: () => context.push('/admin/audit'))]),
        ],
      ),
    );
  }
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
      keterangan: data.value?['tanggal'] == null ? null : 'Per ${data.value!['tanggal']}',
      dok: [Tombol('Perbarui sekarang', kaca: true, memuat: _mengambil, onTap: _perbarui)],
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
                    keterangan: 'Per ${h['satuan']}, ${h['tanggal']}',
                    kanan: Text(rupiah(h['harga'] as int), style: Teks.hl),
                  ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Sumber: ${j['sumber']}. Diambil otomatis pukul 08.00 dan 14.00. Penjual dan admin tidak bisa mengubah angkanya.',
              style: Teks.foot.copyWith(color: context.w.tinta2),
            ),
          ),
        ],
      ),
    );
  }
}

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
import '../belanja/produk_ui.dart';

/// Layar admin 59, 60, dan 62. Semua angka datang dari server apa adanya.
Future<Map<String, dynamic>> _ambil(Ref ref, String path) async {
  if (ref.watch(sesiProvider) == null) return Completer<Map<String, dynamic>>().future;
  return ref.read(apiProvider).ambil(path);
}

final transaksiProvider = FutureProvider.autoDispose((ref) => _ambil(ref, '/admin/transaksi'));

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

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../inti/penyimpanan.dart';
import '../../../inti/sesi.dart';
import '../../../komponen/daftar.dart';
import '../../../komponen/halaman.dart';
import '../../../komponen/keadaan.dart';
import '../../../komponen/lembar.dart';
import '../../../komponen/tombol.dart';
import '../../agen/data.dart';
import '../../agen/model.dart';
import '../../belanja/produk_ui.dart';
import '../../notifikasi/kepala_peran.dart';

/// Bahan listing yang belum sempat terkirim karena tidak ada sinyal.
typedef DrafOffline = ({String kunci, DateTime dibuat, String teks, Uint8List foto, Uint8List? suara});

/// Draf milik akun yang sedang masuk saja.
Future<String> _awalan(Penyimpanan simpan) async => 'draf_${(await simpan.bacaSemua())['uid'] ?? ''}_';

Future<void> simpanDraf(WidgetRef ref, {required Uint8List foto, Uint8List? suara, String teks = ''}) async {
  final simpan = ref.read(penyimpananProvider);
  final kunci = '${await _awalan(simpan)}${DateTime.now().microsecondsSinceEpoch}';
  await simpan.tulis(kunci, jsonEncode({'teks': teks, 'foto': base64Encode(foto), if (suara != null) 'suara': base64Encode(suara)}));
  ref.invalidate(drafOfflineProvider);
}

/// Terlama dulu.
final drafOfflineProvider = FutureProvider.autoDispose<List<DrafOffline>>((ref) async {
  ref.watch(sesiProvider);
  final simpan = ref.read(penyimpananProvider);
  final awalan = await _awalan(simpan);
  final semua = await simpan.bacaSemua();
  return [
    for (final kunci in semua.keys.where((k) => k.startsWith(awalan)).toList()..sort())
      if (jsonDecode(semua[kunci]!) case final Map<String, dynamic> d)
        (
          kunci: kunci,
          dibuat: DateTime.fromMicrosecondsSinceEpoch(int.parse(kunci.substring(awalan.length))),
          teks: d['teks'] as String,
          foto: base64Decode(d['foto'] as String),
          suara: d['suara'] == null ? null : base64Decode(d['suara'] as String),
        ),
  ];
});

String _waktu(DateTime w) {
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(w.day)}/${dua(w.month)}, ${dua(w.hour)}.${dua(w.minute)}';
}

/// Layar 44.
class LayarDrafOffline extends ConsumerStatefulWidget {
  const LayarDrafOffline({super.key});

  @override
  ConsumerState<LayarDrafOffline> createState() => _LayarDrafOfflineState();
}

class _LayarDrafOfflineState extends ConsumerState<LayarDrafOffline> {
  bool _mengirim = false;

  Future<void> _hapus(DrafOffline d) async {
    await ref.read(penyimpananProvider).hapus(d.kunci);
    ref.invalidate(drafOfflineProvider);
  }

  Future<void> _kirim(DrafOffline d) async {
    final status = ref.read(listingProvider).run?.status;
    if (status == StatusRun.berjalan || status == StatusRun.butuhJawaban || status == StatusRun.menungguPersetujuan) {
      return tampilkanPesan(context, 'Selesaikan dulu listing yang sedang dibuka di tab AI.');
    }
    setState(() => _mengirim = true);
    final agen = ref.read(listingProvider.notifier)..baru();
    final berhasil = await agen.bacaListing(d.foto, suara: d.suara, teks: d.teks);
    if (!mounted) return;
    setState(() => _mengirim = false);
    if (!berhasil) return tampilkanPesan(context, ref.read(listingProvider).galat ?? 'Belum terkirim. Coba lagi.');
    await _hapus(d);
    if (mounted) context.go('/toko/listing');
  }

  Future<void> _pilih(DrafOffline d) async {
    final kirim = await bukaLembar<bool>(
      context,
      judul: 'Draf ${_waktu(d.dibuat)}',
      isi: (lembar) => [
        Grup(
          anak: [
            Baris(ikon: 'send', judul: 'Kirim sekarang', onTap: () => Navigator.pop(lembar, true)),
            Baris(ikon: 'close', judul: 'Hapus draf', onTap: () => Navigator.pop(lembar, false)),
          ],
        ),
      ],
    );
    if (kirim == null || !mounted) return;
    await (kirim ? _kirim(d) : _hapus(d));
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(drafOfflineProvider);
    // Tetap hidup selama layar ini terbuka.
    ref.watch(listingProvider);
    final draf = data.value ?? const <DrafOffline>[];
    return Halaman(
      judul: 'Draf offline',
      aksi: const KepalaPeran(),
      dok: [if (draf.isNotEmpty) Tombol('Kirim sekarang', kaca: true, memuat: _mengirim, onTap: () => _kirim(draf.first))],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(drafOfflineProvider),
        tinggi: const [130],
        isi: (daftar) => daftar.isEmpty
            ? const [Keadaan(ikon: 'check', judul: 'Semua sudah terkirim', keterangan: 'Draf yang gagal terkirim karena tidak ada sinyal tersimpan di sini.')]
            : [
                Grup(
                  anak: [
                    for (final d in daftar)
                      Baris(
                        ikon: d.suara == null ? 'doc' : 'mic',
                        judul: d.teks.isEmpty ? 'Cerita suara' : (d.teks.length > 60 ? '${d.teks.substring(0, 60)}...' : d.teks),
                        keterangan: '${_waktu(d.dibuat)}, menunggu sinyal',
                        onTap: _mengirim ? null : () => _pilih(d),
                      ),
                  ],
                ),
                const Petunjuk('wifi', 'Tersimpan di HP ini sampai kamu kirim.'),
              ],
      ),
    );
  }
}

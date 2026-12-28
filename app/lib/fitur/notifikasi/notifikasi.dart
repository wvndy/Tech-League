import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';

/// Layar 09. Mengetuk satu kabar menandainya dibaca lalu membuka layarnya.
class LayarNotifikasi extends ConsumerWidget {
  const LayarNotifikasi({super.key});

  /// Layar tab diganti, layar lain ditumpuk supaya tombol kembali tetap ke sini.
  static const _tab = {'/toko/produk', '/toko/pesanan', '/toko/penawaran', '/pesanan', '/admin/moderasi'};

  Future<void> _dibaca(BuildContext context, WidgetRef ref, [int? id]) async {
    try {
      await ref.read(apiProvider).kirim('/pemberitahuan/dibaca', {'id': ?id});
      ref.invalidate(pemberitahuanProvider);
    } on GalatApi catch (e) {
      if (context.mounted) tampilkanPesan(context, e.pesan);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(pemberitahuanProvider);
    final w = context.w;
    return Halaman(
      judul: 'Notifikasi',
      aksi: ref.watch(sesiProvider)?.peran == Peran.pembeli ? const TombolKeranjang(lonceng: false) : null,
      onSegarkan: () => ref.refresh(pemberitahuanProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(pemberitahuanProvider),
        tinggi: const [220],
        isi: (p) => p.data.isEmpty
            ? const [Keadaan(ikon: 'bell', judul: 'Belum ada notifikasi', keterangan: 'Kabar pesanan dan harga muncul di sini.')]
            : [
                if (p.baru > 0) Tautan('Tandai semua dibaca', onTap: () => _dibaca(context, ref)),
                Grup(
                  anak: [
                    for (final k in p.data)
                      Baris(
                        ikon: k.ikon,
                        judul: k.judul,
                        keterangan: k.isi,
                        panah: false,
                        kanan: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 4,
                          children: [
                            Text(k.waktu, style: Teks.foot.copyWith(color: w.tinta2)),
                            if (k.baru) const Label('Baru'),
                          ],
                        ),
                        onTap: () {
                          if (k.baru) _dibaca(context, ref, k.id);
                          final tujuan = k.tujuan;
                          if (tujuan == null) return;
                          _tab.contains(tujuan) ? context.go(tujuan) : context.push(tujuan);
                        },
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}

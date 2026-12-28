import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/setelan.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../belanja/produk_ui.dart';

/// Layar 10. Hanya setelan yang benar-benar berfungsi yang ditampilkan.
class LayarPengaturan extends ConsumerWidget {
  const LayarPengaturan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setelan = ref.watch(setelanProvider);
    final atur = ref.read(setelanProvider.notifier);
    return Halaman(
      judul: 'Pengaturan',
      aksi: ref.watch(sesiProvider)?.peran == Peran.pembeli ? const TombolKeranjang() : null,
      tab: '/profil',
      isi: [
        const SizedBox(height: 20),
        Semantics(header: true, child: const Text('Tampilan', style: Teks.t3)),
        Segmen(pilihan: const {false: 'Terang', true: 'Gelap'}, terpilih: setelan.gelap, onPilih: atur.aturGelap),
        Grup(
          anak: [
            BarisSakelar(ikon: 'eye', judul: 'Kurangi transparansi', keterangan: 'Menu tampil tanpa efek kaca', nyala: setelan.solid, onUbah: atur.aturSolid),
          ],
        ),
        const SizedBox(height: 26),
        Semantics(header: true, child: const Text('Umum', style: Teks.t3)),
        Grup(
          anak: [
            Baris(
              ikon: 'chat',
              judul: 'Bahasa',
              kanan: Text('Indonesia', style: Teks.sub.copyWith(color: context.w.tinta2)),
            ),
          ],
        ),
      ],
    );
  }
}

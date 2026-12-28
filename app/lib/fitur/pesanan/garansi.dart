import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/tahap.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';

/// Layar 32. Klaim memakai alur laporan yang sama dengan halaman pesanan.
class LayarGaransi extends ConsumerWidget {
  const LayarGaransi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sumber = daftarPesananProvider('berjalan');
    final data = ref.watch(sumber);
    return Halaman(
      judul: 'Garansi segar',
      keterangan: 'Barang tidak segar bisa diklaim sebelum kamu konfirmasi terima.',
      aksi: const TombolKeranjang(),
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      isi: [
        const GarisTahap([
          ('Foto barang', 'Setelah tiba, sebelum konfirmasi'),
          ('Ceritakan masalahnya', 'Dana tetap ditahan'),
          ('Admin meninjau', 'Dana kembali ke kamu atau diteruskan ke penjual'),
        ], kini: 0),
        const Petunjuk('snow', 'Barang dingin yang tiba hangat juga bisa diklaim.'),
        ...tampilkan(
          data,
          onCobaLagi: () => ref.invalidate(sumber),
          tinggi: const [76],
          isi: (daftar) {
            final bisa = [for (final p in daftar) if (p.bisaDiperiksa) p];
            return [
              if (bisa.isEmpty)
                const Petunjuk('box', 'Belum ada pesanan yang bisa diklaim. Tombol klaim muncul setelah barang tiba.')
              else ...[
                const JudulBagian('Buka klaim'),
                Grup(
                  anak: [
                    for (final p in bisa)
                      Baris(ikon: 'alert', judul: p.namaBarang, keterangan: '${p.kode}, ${rupiah(p.total)}', onTap: () => context.push('/pesanan/${p.id}/lapor')),
                  ],
                ),
              ],
            ];
          },
        ),
      ],
    );
  }
}

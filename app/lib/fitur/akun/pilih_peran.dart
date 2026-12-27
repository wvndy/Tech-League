import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/tombol.dart';

/// Layar 02.
class LayarPilihPeran extends ConsumerWidget {
  const LayarPilihPeran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(peranPilihanProvider);
    return Halaman(
      judul: 'Kamu masuk sebagai apa?',
      keterangan: 'Satu akun untuk satu peran.',
      isi: [
        const SizedBox(height: 8),
        for (final p in Peran.values)
          Pilihan(
            ikon: p.ikon,
            judul: p.label,
            keterangan: p.keterangan,
            terpilih: p == pilihan,
            onTap: () => ref.read(peranPilihanProvider.notifier).pilih(p),
          ),
      ],
      dok: [Tombol('Lanjut sebagai ${pilihan.label}', kaca: true, onTap: () => context.push('/masuk'))],
    );
  }
}

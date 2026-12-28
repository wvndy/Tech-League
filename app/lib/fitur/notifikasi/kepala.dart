import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../komponen/tombol.dart';
import 'data.dart';

/// Pil di kanan atas: tombol milik peran ini, lalu lonceng notifikasi.
class Kepala extends ConsumerWidget {
  const Kepala(this.tombol, {super.key, this.lonceng = true});

  final Widget tombol;

  /// Salah di layar notifikasi itu sendiri.
  final bool lonceng;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baru = lonceng ? ref.watch(pemberitahuanProvider).value?.baru ?? 0 : 0;
    return KapsulKepala([
      tombol,
      if (lonceng)
        TombolPil(
          'bell',
          label: baru == 0 ? 'Notifikasi' : 'Notifikasi, $baru baru',
          titik: baru > 0,
          onTap: () => context.push('/notifikasi'),
        ),
    ]);
  }
}

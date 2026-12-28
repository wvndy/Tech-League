import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../admin/kasus.dart';
import '../belanja/produk_ui.dart';
import '../penjual/penjual_ui.dart';

/// Tombol kepala sesuai peran, untuk layar yang dipakai lebih dari satu peran.
class KepalaPeran extends ConsumerWidget {
  const KepalaPeran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(sesiProvider)?.peran) {
    null => const SizedBox.shrink(),
    Peran.pembeli => const TombolKeranjang(),
    Peran.admin => const TombolTindakan(),
    _ => const TombolPenawaran(),
  };
}

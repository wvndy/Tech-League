import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';

/// Perilaku yang sama di semua form akun: periksa kolom, kirim, lalu tampilkan galat.
abstract class KeadaanFormulir<T extends ConsumerStatefulWidget> extends ConsumerState<T> {
  bool memuat = false;
  String? galatUmum;
  Map<String, String?> galat = {};

  /// Benar jika semua kolom lolos.
  bool periksa(Map<String, String?> hasil) {
    setState(() {
      galat = hasil;
      galatUmum = null;
    });
    return hasil.values.every((g) => g == null);
  }

  Future<void> kirim(Future<void> Function() kerja, {bool Function(GalatApi)? tangani}) async {
    if (memuat) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      memuat = true;
      galatUmum = null;
    });
    try {
      await kerja();
    } on GalatApi catch (e) {
      if (!mounted || (tangani?.call(e) ?? false)) return;
      setState(() {
        galat = {for (final k in galat.keys) k: e.kolom(k)};
        if (galat.values.every((g) => g == null)) galatUmum = e.pesan;
      });
    } finally {
      if (mounted) setState(() => memuat = false);
    }
  }
}

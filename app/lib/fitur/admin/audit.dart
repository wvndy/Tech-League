import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';

/// Layar 61.
class LayarAudit extends ConsumerStatefulWidget {
  const LayarAudit({super.key});

  @override
  ConsumerState<LayarAudit> createState() => _LayarAuditState();
}

class _LayarAuditState extends ConsumerState<LayarAudit> {
  String _pelaku = 'semua';

  static String _ikon(String pelaku) => switch (pelaku) {
    'Agen' => 'spark',
    'Admin' => 'shield',
    'Sistem' => 'gear',
    _ => 'user',
  };

  @override
  Widget build(BuildContext context) {
    final sumber = auditProvider(_pelaku);
    final data = ref.watch(sumber);
    return Halaman(
      judul: 'Audit log',
      keterangan: data.hasValue ? 'Hari ini, ${data.requireValue.tanggal}' : 'Hari ini',
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      isi: [
        Keping(
          pilihan: const {'semua': 'Semua', 'agen': 'Agen', 'admin': 'Admin', 'sistem': 'Sistem'},
          terpilih: _pelaku,
          onPilih: (p) => setState(() => _pelaku = p),
        ),
        ...tampilkan(
          data,
          onCobaLagi: () => ref.invalidate(sumber),
          tinggi: const [220],
          isi: (a) => a.catatan.isEmpty
              ? const [Keadaan(ikon: 'doc', judul: 'Belum ada catatan', keterangan: 'Yang terjadi hari ini muncul di sini.')]
              : [
                  Grup(
                    anak: [for (final c in a.catatan) Baris(ikon: _ikon(c.pelaku), judul: c.teks, keterangan: '${c.pelaku}, ${c.jam}')],
                  ),
                ],
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'daftar.dart';

/// Tahap berurutan. Titik kuning adalah tahap yang sedang berjalan, yaitu urutan ke-[kini].
class GarisTahap extends StatelessWidget {
  const GarisTahap(this.tahap, {super.key, required this.kini});

  final List<(String, String)> tahap;
  final int kini;

  @override
  Widget build(BuildContext context) => Grup(
    anak: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [for (final (i, (judul, isi)) in tahap.indexed) _Titik(judul, isi, lewat: i < kini, kini: i == kini, terakhir: i == tahap.length - 1)],
        ),
      ),
    ],
  );
}

class _Titik extends StatelessWidget {
  const _Titik(this.judul, this.isi, {required this.lewat, required this.kini, required this.terakhir});

  final String judul, isi;
  final bool lewat, kini, terakhir;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final redup = !lewat && !kini;
    return Semantics(
      container: true,
      label: lewat ? 'Selesai' : (kini ? 'Sedang berjalan' : 'Belum'),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            SizedBox(
              width: 22,
              child: Column(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: kini ? w.kuningLembut : null),
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: lewat ? w.utama : (kini ? w.kuning : w.isian2)),
                    ),
                  ),
                  if (!terakhir) Expanded(child: Container(width: 2, color: lewat ? w.utama : w.isian2)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: terakhir ? 0 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: Teks.sub.copyWith(fontWeight: redup ? null : FontWeight.w600, color: redup ? w.tinta2 : null),
                    ),
                    Text(isi, style: Teks.sub.copyWith(color: w.tinta2)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../inti/format.dart';
import '../inti/tema.dart';

/// Diagram batang sederhana. Batang terakhir (hari atau bulan ini) ditandai.
class Batang extends StatelessWidget {
  const Batang(this.data, {super.key});

  final List<({String label, int nilai})> data;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final atas = data.fold(0, (t, d) => d.nilai > t ? d.nilai : t);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 8,
        children: [
          for (final (i, d) in data.indexed)
            Expanded(
              child: Semantics(
                label: '${d.label} ${rupiah(d.nilai)}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Container(
                      // Hari tanpa penjualan tetap digambar sebagai garis tipis.
                      height: atas == 0 ? 3 : 3 + 100 * d.nilai / atas,
                      decoration: BoxDecoration(
                        color: i == data.length - 1 ? w.utama : w.isian2,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(d.label, style: Teks.foot.copyWith(color: w.tinta2)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

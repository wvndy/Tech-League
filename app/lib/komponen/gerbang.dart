import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';

/// Batas yang jelas antara tindakan pengguna dan agen.
class Gerbang extends StatelessWidget {
  const Gerbang({super.key, required this.setelahSetuju, required this.tidakAkan});

  final List<String> setelahSetuju, tidakAkan;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    Widget baris(String ikon, String teks, Color warna) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Ikon(ikon, ukuran: 18, tebal: 2.2, warna: warna),
          Expanded(child: Text(teks, style: Teks.sub)),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: w.permukaan, borderRadius: BorderRadius.circular(26)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text('Setelah kamu setuju', style: Teks.hl),
          ),
          for (final t in setelahSetuju) baris('check', t, w.utamaTinta),
          const SizedBox(height: 10),
          ColoredBox(
            color: w.isian,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Agen tidak akan',
                      style: Teks.foot.copyWith(color: w.tinta2, fontWeight: FontWeight.w600),
                    ),
                  ),
                  for (final t in tidakAkan) baris('close', t, w.tinta2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

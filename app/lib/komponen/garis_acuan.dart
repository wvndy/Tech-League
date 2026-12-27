import 'package:flutter/material.dart';

import '../inti/format.dart';
import '../inti/tema.dart';

/// Garis harga: tanda tegak di tengah adalah harga acuan, titik adalah harga jual.
/// Titik di kiri berarti lebih murah. Rumusnya sama dengan gpos() di ui.js.
class GarisAcuan extends StatelessWidget {
  const GarisAcuan({super.key, required this.harga, required this.acuan, this.besar = false});

  final int harga, acuan;
  final bool besar;

  static double posisi(int harga, int acuan) => (50 + (harga / acuan - 1) * 190).clamp(3, 97).toDouble();

  static String banding(int harga, int acuan) {
    if (harga == acuan) return 'Sama dengan acuan';
    final persen = ((harga / acuan - 1).abs() * 100).round();
    return '${persen == 0 ? 'Kurang dari 1' : persen}% di ${harga < acuan ? 'bawah' : 'atas'} acuan';
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${banding(harga, acuan)} ${rupiah(acuan)}',
    child: CustomPaint(size: Size(double.infinity, besar ? 26 : 12), painter: _Pelukis(posisi(harga, acuan) / 100, harga > acuan, besar, context.w)),
  );
}

class _Pelukis extends CustomPainter {
  const _Pelukis(this.posisi, this.mahal, this.besar, this.w);

  final double posisi;
  final bool mahal, besar;
  final WarnaJala w;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2, tengah = size.width / 2, x = size.width * posisi;
    final tebal = besar ? 4.0 : 2.0;
    final warna = Paint()..color = mahal ? w.merah : w.utama;
    canvas
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - tebal / 2, size.width, tebal), Radius.circular(tebal / 2)), Paint()..color = w.isian2)
      ..drawRect(Rect.fromLTRB(x < tengah ? x : tengah, y - tebal / 2, x < tengah ? tengah : x, y + tebal / 2), warna)
      ..drawRect(Rect.fromCenter(center: Offset(tengah, y), width: 2, height: besar ? 22 : 12), Paint()..color = w.tinta);
    if (besar) canvas.drawCircle(Offset(x, y), 11, Paint()..color = w.latar);
    canvas.drawCircle(Offset(x, y), besar ? 8 : 4, warna);
  }

  @override
  bool shouldRepaint(_Pelukis lama) => lama.posisi != posisi || lama.mahal != mahal || lama.w != w;
}

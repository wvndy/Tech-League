import 'package:flutter/material.dart';

import '../../inti/tema.dart';

/// Garis harga acuan per hari, dengan garis lurus untuk harga termurah di JALA.
class GrafikHarga extends StatelessWidget {
  const GrafikHarga(this.nilai, {super.key, this.patokan});

  final List<int> nilai;
  final int? patokan;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 150,
    width: double.infinity,
    child: ExcludeSemantics(child: CustomPaint(painter: _Pelukis(nilai, patokan, context.w.utama, context.w.tinta))),
  );
}

class _Pelukis extends CustomPainter {
  _Pelukis(this.nilai, this.patokan, this.warnaGaris, this.warnaPatokan);

  final List<int> nilai;
  final int? patokan;
  final Color warnaGaris, warnaPatokan;

  @override
  void paint(Canvas kanvas, Size ukuran) {
    final semua = [...nilai, ?patokan];
    if (semua.isEmpty) return;
    var bawah = semua.reduce((a, b) => a < b ? a : b).toDouble();
    var atas = semua.reduce((a, b) => a > b ? a : b).toDouble();
    if (atas == bawah) {
      atas += 1;
      bawah -= 1;
    }
    const sisa = 8.0;
    double y(num v) => sisa + (atas - v) / (atas - bawah) * (ukuran.height - sisa * 2);
    double x(int i) => nilai.length < 2 ? ukuran.width / 2 : sisa + i / (nilai.length - 1) * (ukuran.width - sisa * 2);

    if (patokan case final p?) {
      kanvas.drawLine(Offset(0, y(p)), Offset(ukuran.width, y(p)), Paint()..color = warnaPatokan..strokeWidth = 1.5);
    }
    if (nilai.isEmpty) return;
    final jalur = Path()..moveTo(x(0), y(nilai.first));
    for (var i = 1; i < nilai.length; i++) {
      jalur.lineTo(x(i), y(nilai[i]));
    }
    kanvas.drawPath(
      jalur,
      Paint()
        ..color = warnaGaris
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    kanvas.drawCircle(Offset(x(nilai.length - 1), y(nilai.last)), 4.5, Paint()..color = warnaGaris);
  }

  @override
  bool shouldRepaint(_Pelukis lama) => lama.nilai != nilai || lama.patokan != patokan || lama.warnaGaris != warnaGaris;
}

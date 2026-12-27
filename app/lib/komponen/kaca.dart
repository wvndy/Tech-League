import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../inti/setelan.dart';
import '../inti/tema.dart';

/// Semua efek kaca di aplikasi lewat widget ini: blur, isian tembus, dan garis tepi.
/// Kartu, daftar, dan form tidak memakainya.
class KacaJala extends ConsumerWidget {
  const KacaJala({super.key, required this.child, this.radius = 22, this.warna, this.warnaSolid, this.blur = 22});

  final Widget child;
  final double radius, blur;
  final Color? warna, warnaSolid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final solid = ref.watch(setelanProvider.select((s) => s.solid));
    final sudut = BorderRadius.circular(radius);
    final isi = DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? warnaSolid ?? w.permukaan : warna ?? w.kaca,
        borderRadius: sudut,
        border: Border.all(color: solid ? w.garis : w.kacaTepi, width: solid ? 1 : .5),
      ),
      child: child,
    );
    return CustomPaint(
      painter: _BayanganLuar(radius, w.bayangan),
      child: ClipRRect(
        borderRadius: sudut,
        child: solid
            ? isi
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: isi,
              ),
      ),
    );
  }
}

/// Bayangan hanya di luar bentuk, supaya tidak mengotori kaca yang tembus pandang.
class _BayanganLuar extends CustomPainter {
  const _BayanganLuar(this.radius, this.warna);

  final double radius;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final bentuk = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect((Offset.zero & size).inflate(60))
          ..addRRect(bentuk),
      )
      ..drawRRect(
        bentuk.shift(const Offset(0, 8)),
        Paint()
          ..color = warna
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_BayanganLuar lama) => lama.radius != radius || lama.warna != warna;
}

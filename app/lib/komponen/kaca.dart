import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../inti/setelan.dart';
import '../inti/tema.dart';

/// Matikan dengan --dart-define=REFRAKSI=false jika kaca tampak bergeser di suatu HP.
const _pakaiRefraksi = bool.fromEnvironment('REFRAKSI', defaultValue: true);

ui.FragmentProgram? _program;

/// Dipanggil sekali sebelum runApp. Tanpa Impeller, kaca memakai blur biasa.
Future<void> muatKaca() async {
  if (!_pakaiRefraksi || !ui.ImageFilter.isShaderFilterSupported) return;
  try {
    _program = await ui.FragmentProgram.fromAsset('shaders/kaca.frag');
  } on Exception {
    // Shader gagal dimuat: tetap jalan dengan blur.
  }
}

/// Semua efek kaca di aplikasi lewat widget ini.
/// Kartu, daftar, dan form tidak memakainya.
class KacaJala extends ConsumerWidget {
  const KacaJala({super.key, required this.child, this.radius = 22, this.warna, this.warnaSolid, this.tebal = false});

  final Widget child;
  final double radius;
  final Color? warna, warnaSolid;

  /// Benar untuk lembar: blur lebih kuat supaya teksnya terbaca.
  final bool tebal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final solid = ref.watch(setelanProvider.select((s) => s.solid));
    final sudut = BorderRadius.circular(radius);
    final isi = DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? warnaSolid ?? w.permukaan : warna ?? w.kaca,
        borderRadius: sudut,
        border: solid ? Border.all(color: w.garis) : null,
      ),
      child: solid ? child : CustomPaint(foregroundPainter: KilauKaca(radius, w.kacaTepi, w.kacaRendah), child: child),
    );
    return CustomPaint(
      painter: _BayanganLuar(radius, w.bayangan),
      child: ClipRRect(
        borderRadius: sudut,
        child: solid ? isi : LensaKaca(radius: radius, tebal: tebal, dpr: MediaQuery.devicePixelRatioOf(context), child: isi),
      ),
    );
  }
}

/// Membiaskan isi di belakang kaca. Publik supaya tes bisa memastikan mode solid mematikannya.
class LensaKaca extends SingleChildRenderObjectWidget {
  const LensaKaca({super.key, required this.radius, required this.tebal, required this.dpr, required super.child});

  final double radius, dpr;
  final bool tebal;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLensa(radius, tebal, dpr);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderLensa).ubah(radius, tebal, dpr);
}

class _RenderLensa extends RenderProxyBox {
  _RenderLensa(this._radius, this._tebal, this._dpr);

  double _radius, _dpr;
  bool _tebal;
  ui.ImageFilter? _filter;
  Object? _kunci;

  void ubah(double radius, bool tebal, double dpr) {
    if (radius == _radius && tebal == _tebal && dpr == _dpr) return;
    _radius = radius;
    _tebal = tebal;
    _dpr = dpr;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  /// Dipanggil setiap kali lapisan disusun, supaya lensa ikut saat halaman atau lembar bergeser.
  ui.ImageFilter _saring() {
    final posisi = _program == null || !attached ? Offset.zero : localToGlobal(Offset.zero);
    final kunci = (posisi, size, _radius, _dpr, _tebal);
    if (kunci != _kunci || _filter == null) {
      _kunci = kunci;
      _filter = _buat(posisi);
    }
    return _filter!;
  }

  ui.ImageFilter _buat(Offset posisi) {
    final program = _program;
    final blur = program == null ? (_tebal ? 26.0 : 14.0) : (_tebal ? 24.0 : 14.0);
    final kabur = ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.clamp);
    if (program == null) return ui.ImageFilter.compose(outer: _jenuh(1.8), inner: kabur);
    final kecil = math.min(size.width, size.height);
    final nilai = [
      posisi.dx * _dpr,
      posisi.dy * _dpr,
      size.width * _dpr,
      size.height * _dpr,
      _radius * _dpr,
      math.min(24.0, kecil * .42) * _dpr,
      math.min(64.0, kecil * .95) / 2 * _dpr,
      1.7,
    ];
    // Shader baru setiap bentuk atau letaknya berubah. Indeks 0 dan 1 (ukuran tekstur) diisi mesin.
    final shader = program.fragmentShader();
    for (var i = 0; i < nilai.length; i++) {
      shader.setFloat(i + 2, nilai[i]);
    }
    return ui.ImageFilter.compose(outer: ui.ImageFilter.shader(shader), inner: kabur);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || size.isEmpty) {
      layer = null;
      return;
    }
    final lapisan = (layer as _LapisanLensa?) ?? _LapisanLensa(_saring);
    layer = lapisan;
    context.pushLayer(lapisan, super.paint, offset);
  }
}

class _LapisanLensa extends BackdropFilterLayer {
  _LapisanLensa(this._saring);

  final ui.ImageFilter Function() _saring;

  @override
  ui.ImageFilter? get filter => _saring();

  @override
  bool get alwaysNeedsAddToScene => true;
}

/// Sama dengan saturate() di CSS.
ui.ColorFilter _jenuh(double s) {
  const r = .2126, g = .7152, b = .0722;
  return ui.ColorFilter.matrix([
    r + (1 - r) * s, g - g * s, b - b * s, 0, 0, //
    r - r * s, g + (1 - g) * s, b - b * s, 0, 0, //
    r - r * s, g - g * s, b + (1 - b) * s, 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}

/// Pantulan cahaya di tepi kaca: terang di kiri atas, redup di kanan bawah, dan pendar tipis di dalam.
class KilauKaca extends CustomPainter {
  const KilauKaca(this.radius, this.terang, this.redup);

  final double radius;
  final Color terang, redup;

  @override
  void paint(Canvas canvas, Size size) {
    final kotak = Offset.zero & size;
    final bentuk = RRect.fromRectAndRadius(kotak, Radius.circular(radius));
    canvas
      ..save()
      ..clipRRect(bentuk)
      ..drawRRect(
        bentuk,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = redup.withValues(alpha: redup.a * .7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..restore()
      ..drawRRect(
        bentuk.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = ui.Gradient.linear(
            kotak.topLeft,
            kotak.bottomRight,
            [terang, redup.withValues(alpha: redup.a * .35), redup],
            const [0, .5, 1],
          ),
      );
  }

  @override
  bool shouldRepaint(KilauKaca lama) => lama.radius != radius || lama.terang != terang || lama.redup != redup;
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
        bentuk.shift(const Offset(0, 10)),
        Paint()
          ..color = warna
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
      )
      ..drawRRect(
        bentuk.shift(const Offset(0, 1)),
        Paint()
          ..color = warna.withValues(alpha: warna.a * .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_BayanganLuar lama) => lama.radius != radius || lama.warna != warna;
}

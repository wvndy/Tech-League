import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../inti/peran.dart';
import '../inti/sesi.dart';
import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';
import 'tombol.dart';

/// Posisi pil terakhir. Setiap layar punya tab bar sendiri, jadi pil di layar
/// baru meluncur dari tempat pil di layar sebelumnya.
final _posisiPil = Provider((ref) {
  ref.watch(sesiProvider);
  return <int>[];
});

/// Jarak tab bar dari tepi bawah layar: 22 seperti JALA UI, atau lebih tinggi
/// kalau bilah sistem HP butuh tempat. Dok, bilah, dan kotak tulis mengikuti angka ini.
double alasBawah(BuildContext context) => math.max(22, MediaQuery.paddingOf(context).bottom + 8);

/// Tab bar kaca. Isinya tergantung peran yang sedang masuk. [lokasi] adalah rute tab yang aktif.
class BilahTab extends ConsumerStatefulWidget {
  const BilahTab({super.key, required this.lokasi, this.kecil = false, this.onBesarkan});

  final String lokasi;

  /// Hanya tab aktif yang tampil, supaya bilah keranjang punya tempat.
  final bool kecil;
  final VoidCallback? onBesarkan;

  @override
  ConsumerState<BilahTab> createState() => _BilahTabState();
}

class _BilahTabState extends ConsumerState<BilahTab> with SingleTickerProviderStateMixin {
  late final _luncur = AnimationController(vsync: this, duration: const Duration(milliseconds: 460), value: 1);
  double _dari = 0;
  int? _ke;

  /// Posisi jari saat menyeret, dalam satuan tab.
  double? _seret;

  @override
  void dispose() {
    _luncur.dispose();
    super.dispose();
  }

  void _arahkan(int ke) {
    final ingat = ref.read(_posisiPil);
    final asal = _ke ?? (ingat.isEmpty ? ke : ingat.first);
    ingat
      ..clear()
      ..add(ke);
    if (ke == _ke) return;
    _ke = ke;
    _dari = asal.toDouble();
    if (asal != ke && !MediaQuery.disableAnimationsOf(context)) _luncur.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final peran = ref.watch(sesiProvider)?.peran;
    if (peran == null) return const SizedBox.shrink();
    final w = context.w;
    final tab = tabUntuk(peran);
    final aktif = math.max(0, tab.indexWhere((t) => t.rute == widget.lokasi));
    _arahkan(aktif);

    final kecil = widget.kecil;
    final lebarPenuh = math.min(MediaQuery.sizeOf(context).width - 32, tab.length < 4 ? tab.length * 88.0 : double.infinity);

    return Positioned(
      left: 16,
      right: 16,
      bottom: alasBawah(context),
      child: Align(
        alignment: kecil ? Alignment.bottomLeft : Alignment.bottomCenter,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 420),
          curve: const Cubic(.3, 1.2, .5, 1),
          width: kecil ? 62 : lebarPenuh,
          child: KacaJala(
            radius: 31,
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: SizedBox(
                  height: 54,
                  child: kecil
                      ? Tekan(
                          label: 'Buka tab bar',
                          onTap: widget.onBesarkan,
                          child: DecoratedBox(
                            decoration: BoxDecoration(color: w.pil, borderRadius: BorderRadius.circular(27)),
                            child: Center(child: _IsiTab(tab[aktif], aktif: true)),
                          ),
                        )
                      : LayoutBuilder(builder: (context, batas) => _penuh(context, batas.maxWidth / tab.length, tab, aktif)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _penuh(BuildContext context, double lebar, List<TabJala> tab, int aktif) {
    final w = context.w;
    final akhir = tab.length - 1;
    final sorot = _seret == null ? aktif : _seret!.round().clamp(0, akhir);

    double posisiJari(double x) => (x / lebar - .5).clamp(0, akhir).toDouble();

    void lepas() {
      final jari = _seret;
      if (jari == null) return;
      final ke = jari.round().clamp(0, akhir);
      // Pil melanjutkan dari posisi jari.
      _ke = ke;
      _dari = jari;
      ref.read(_posisiPil)
        ..clear()
        ..add(ke);
      setState(() => _seret = null);
      _luncur.forward(from: 0);
      if (tab[ke].rute != widget.lokasi) context.go(tab[ke].rute);
    }

    return GestureDetector(
      onHorizontalDragStart: (d) => setState(() => _seret = posisiJari(d.localPosition.dx)),
      onHorizontalDragUpdate: (d) => setState(() => _seret = posisiJari(d.localPosition.dx)),
      onHorizontalDragEnd: (_) => lepas(),
      onHorizontalDragCancel: lepas,
      child: AnimatedBuilder(
        animation: _luncur,
        builder: (context, _) {
          final seret = _seret;
          final t = const Cubic(.3, 1.35, .5, 1).transform(_luncur.value);
          final posisi = seret ?? _dari + (_ke! - _dari) * t;
          // Pil melar di tengah perjalanan, seperti tetesan.
          final melar = seret == null && _dari != _ke ? math.sin(math.pi * _luncur.value) : 0.0;
          final angkat = seret == null ? 0.0 : 7.0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: posisi * lebar,
                width: lebar,
                top: -angkat,
                bottom: -angkat,
                child: Transform.scale(
                  scaleX: 1 + .28 * melar,
                  scaleY: 1 + .1 * melar,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: w.pil,
                      borderRadius: BorderRadius.circular(27 + angkat),
                      boxShadow: seret == null
                          ? [BoxShadow(color: w.bayangan.withValues(alpha: .12), blurRadius: 10, offset: const Offset(0, 2))]
                          : [BoxShadow(color: w.bayangan, blurRadius: 18, offset: const Offset(0, 6))],
                    ),
                    child: CustomPaint(foregroundPainter: KilauKaca(27 + angkat, w.kacaTepi, w.kacaRendah)),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, t) in tab.indexed)
                    Expanded(
                      child: Tekan(
                        onTap: () => context.go(t.rute),
                        terpilih: i == aktif,
                        child: AnimatedScale(
                          scale: seret != null && i == sorot ? 1.12 : 1,
                          duration: const Duration(milliseconds: 180),
                          child: SizedBox(height: 54, child: _IsiTab(t, aktif: i == sorot)),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _IsiTab extends StatelessWidget {
  const _IsiTab(this.tab, {required this.aktif});

  final TabJala tab;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final warna = aktif ? w.utamaTinta : w.tinta;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 1,
      children: [
        if (tab.ikon == 'spark')
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: w.kacaUtama, shape: BoxShape.circle),
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: w.kacaRendah),
            ),
            child: Ikon(tab.ikon, ukuran: 19, warna: w.diUtama),
          )
        else
          Ikon(tab.ikon, ukuran: 25, tebal: 2, warna: warna, isi: aktif),
        // Tetap satu baris di HP sempit atau huruf besar.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(tab.label, maxLines: 1, style: Teks.tab.copyWith(color: warna)),
        ),
      ],
    );
  }
}

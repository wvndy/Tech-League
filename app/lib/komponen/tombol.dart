import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';

/// Efek mengecil saat ditekan, dipakai semua tombol.
class Tekan extends StatefulWidget {
  const Tekan({super.key, required this.child, required this.onTap, this.label, this.terpilih});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool? terpilih;

  @override
  State<Tekan> createState() => _TekanState();
}

class _TekanState extends State<Tekan> {
  bool _turun = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: widget.onTap != null,
    selected: widget.terpilih,
    label: widget.label,
    child: InkWell(
      onTap: widget.onTap,
      onHighlightChanged: (v) => setState(() => _turun = v),
      highlightColor: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedScale(scale: _turun ? .97 : 1, duration: const Duration(milliseconds: 150), child: widget.child),
    ),
  );
}

enum GayaTombol { utama, kedua, bahaya }

class Tombol extends StatelessWidget {
  const Tombol(this.label, {super.key, required this.onTap, this.gaya = GayaTombol.utama, this.kaca = false, this.memuat = false});

  final String label;
  final VoidCallback? onTap;
  final GayaTombol gaya;

  /// Benar hanya untuk tombol aksi melayang di dok.
  final bool kaca, memuat;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final aktif = onTap != null && !memuat;
    final (latar, tinta) = !aktif
        ? (w.isian, w.tinta2)
        : switch (gaya) {
            GayaTombol.utama => (w.utama, w.diUtama),
            GayaTombol.kedua => (kaca ? w.permukaan : w.isian, w.tinta),
            GayaTombol.bahaya => (w.merahLembut, w.merah),
          };
    final isi = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (memuat) ...[SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: tinta)), const SizedBox(width: 8)],
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Teks.hl.copyWith(color: tinta),
            ),
          ),
        ],
      ),
    );
    return Tekan(
      onTap: aktif ? onTap : null,
      child: kaca
          ? KacaJala(
              radius: 26,
              warnaSolid: latar,
              warna: !aktif || gaya == GayaTombol.bahaya ? latar : (gaya == GayaTombol.utama ? w.kacaUtama : w.kaca),
              child: isi,
            )
          : DecoratedBox(
              decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(26)),
              child: isi,
            ),
    );
  }
}

class Tautan extends StatelessWidget {
  const Tautan(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
      child: Align(
        alignment: Alignment.centerLeft,
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: onTap == null ? context.w.tinta2 : context.w.utamaTinta),
        ),
      ),
    ),
  );
}

/// Tombol bulat kaca 44x44 untuk navigasi atas.
class TombolBulat extends StatelessWidget {
  const TombolBulat(this.ikon, {super.key, required this.label, required this.onTap});

  final String ikon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    label: label,
    child: KacaJala(
      child: SizedBox.square(dimension: 44, child: Center(child: Ikon(ikon))),
    ),
  );
}

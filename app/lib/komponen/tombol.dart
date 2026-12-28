import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';

/// Efek mengecil saat ditekan, dipakai semua tombol.
class Tekan extends StatefulWidget {
  const Tekan({super.key, required this.child, required this.onTap, this.label, this.terpilih, this.skala = .97});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool? terpilih;

  /// Kaca membesar saat disentuh, tombol solid mengecil.
  final double skala;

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
      child: AnimatedScale(
        scale: _turun ? widget.skala : 1,
        duration: const Duration(milliseconds: 300),
        curve: const Cubic(.3, 1.7, .5, 1),
        child: widget.child,
      ),
    ),
  );
}

enum GayaTombol { utama, kedua, bahaya }

class Tombol extends StatelessWidget {
  const Tombol(this.label, {super.key, required this.onTap, this.gaya = GayaTombol.utama, this.kaca = false, this.memuat = false, this.ikon});

  final String label;
  final VoidCallback? onTap;
  final GayaTombol gaya;
  final String? ikon;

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
      constraints: BoxConstraints(minHeight: kaca ? 54 : 52),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (memuat) ...[SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: tinta)), const SizedBox(width: 8)],
          if (ikon != null) ...[Ikon(ikon!, ukuran: 20, warna: tinta), const SizedBox(width: 8)],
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
      skala: kaca ? 1.03 : .97,
      child: kaca
          ? KacaJala(
              radius: 27,
              warnaSolid: latar,
              warna: !aktif ? w.lembar : (gaya == GayaTombol.bahaya ? latar : (gaya == GayaTombol.utama ? w.kacaUtama : w.kaca)),
              child: isi,
            )
          : DecoratedBox(
              decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(26)),
              child: isi,
            ),
    );
  }
}

/// Pil kecil untuk aksi di dalam kartu, misalnya "Lacak" atau "Batalkan".
class TombolAksi extends StatelessWidget {
  const TombolAksi(this.label, {super.key, required this.onTap, this.utama = false});

  final String label;
  final bool utama;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tekan(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(color: utama ? context.w.utama : context.w.isian, borderRadius: BorderRadius.circular(22)),
      child: Text(
        label,
        style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: utama ? context.w.diUtama : null),
      ),
    ),
  );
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
    skala: 1.09,
    child: KacaJala(
      child: SizedBox.square(dimension: 44, child: Center(child: Ikon(ikon))),
    ),
  );
}

/// Tombol kaca dengan angka kuning di pojoknya.
class TombolLencana extends StatelessWidget {
  const TombolLencana(this.ikon, {super.key, required this.label, required this.angka, required this.onTap});

  final String ikon, label;
  final int angka;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      TombolBulat(ikon, label: label, onTap: onTap),
      if (angka > 0)
        Positioned(
          top: 4,
          right: 3,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minWidth: 17),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(color: context.w.kuning, borderRadius: BorderRadius.circular(9)),
                child: Text(
                  '$angka',
                  textAlign: TextAlign.center,
                  style: Teks.tab.copyWith(color: context.w.diKuning, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

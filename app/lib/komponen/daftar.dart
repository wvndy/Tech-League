import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Kartu solid berisi baris dengan garis pemisah.
class Grup extends StatelessWidget {
  const Grup({super.key, required this.anak});

  final List<Widget> anak;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Material(
      color: context.w.permukaan,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, a) in anak.indexed) ...[if (i > 0) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: context.w.garis), a],
        ],
      ),
    ),
  );
}

class Baris extends StatelessWidget {
  const Baris({super.key, required this.judul, this.ikon, this.keterangan, this.kanan, this.onTap});

  final String judul;
  final String? ikon, keterangan;
  final Widget? kanan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final isi = Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          if (ikon != null) Ikon(ikon!, warna: w.utamaTinta),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: Teks.hl),
                if (keterangan != null) Text(keterangan!, style: Teks.sub.copyWith(color: w.tinta2)),
              ],
            ),
          ),
          if (kanan != null) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: kanan!),
          if (onTap != null) Ikon('chev', ukuran: 15, warna: w.tinta2),
        ],
      ),
    );
    if (onTap == null) return isi;
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, highlightColor: w.isian, child: isi),
    );
  }
}

class BarisSakelar extends StatelessWidget {
  const BarisSakelar({super.key, required this.ikon, required this.judul, required this.keterangan, required this.nyala, required this.onUbah});

  final String ikon, judul, keterangan;
  final bool nyala;
  final ValueChanged<bool> onUbah;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    // Seluruh baris bisa diketuk, bukan hanya sakelarnya.
    return MergeSemantics(
      child: Semantics(
        toggled: nyala,
        child: InkWell(
          onTap: () => onUbah(!nyala),
          highlightColor: w.isian,
          child: Baris(
            ikon: ikon,
            judul: judul,
            keterangan: keterangan,
            kanan: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 52,
              height: 30,
              padding: const EdgeInsets.all(2),
              alignment: nyala ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(color: nyala ? w.utama : w.isian2, borderRadius: BorderRadius.circular(15)),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: w.kenop, shape: BoxShape.circle),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pilihan bersebelahan, misalnya Email atau Nomor HP.
class Segmen<T> extends StatelessWidget {
  const Segmen({super.key, required this.pilihan, required this.terpilih, required this.onPilih});

  final Map<T, String> pilihan;
  final T terpilih;
  final ValueChanged<T> onPilih;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: w.isian, borderRadius: BorderRadius.circular(25)),
      child: Row(
        children: [
          for (final p in pilihan.entries)
            Expanded(
              child: Tekan(
                onTap: () => onPilih(p.key),
                terpilih: p.key == terpilih,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.key == terpilih ? w.permukaan : w.permukaan.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [if (p.key == terpilih) BoxShadow(color: w.bayangan, blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: Text(
                    p.value,
                    style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: p.key == terpilih ? w.tinta : w.tinta2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Petunjuk extends StatelessWidget {
  const Petunjuk(this.ikon, this.teks, {super.key});

  final String ikon, teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Ikon(ikon, ukuran: 20, warna: context.w.utamaTinta),
        Expanded(
          child: Text(teks, style: Teks.sub.copyWith(color: context.w.tinta2)),
        ),
      ],
    ),
  );
}

/// Kotak peringatan untuk galat yang tidak terikat satu kolom.
class KotakGalat extends StatelessWidget {
  const KotakGalat(this.pesan, {super.key});

  final String pesan;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: context.w.merahLembut, borderRadius: BorderRadius.circular(20)),
      child: Text(pesan, style: Teks.sub.copyWith(color: context.w.merah)),
    ),
  );
}

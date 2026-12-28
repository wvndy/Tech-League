import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'tombol.dart';

/// Tampilan kosong atau gagal, dengan satu tombol tindakan bila perlu.
class Keadaan extends StatelessWidget {
  const Keadaan({super.key, required this.ikon, required this.judul, required this.keterangan, this.tombol, this.onTap});

  const Keadaan.gagal(String pesan, {Key? key, required VoidCallback onCobaLagi})
    : this(key: key, ikon: 'alert', judul: 'Belum bisa dimuat', keterangan: pesan, tombol: 'Coba lagi', onTap: onCobaLagi);

  final String ikon, judul, keterangan;
  final String? tombol;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 64, 16, 20),
    child: Column(
      children: [
        Ikon(ikon, ukuran: 44, warna: context.w.utamaTinta, tebal: 1.5),
        const SizedBox(height: 14),
        Text(judul, style: Teks.t2, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        if (keterangan.isNotEmpty) Text(
          keterangan,
          style: Teks.sub.copyWith(color: context.w.tinta2),
          textAlign: TextAlign.center,
        ),
        if (tombol != null) ...[const SizedBox(height: 18), IntrinsicWidth(child: Tombol(tombol!, onTap: onTap))],
      ],
    ),
  );
}

/// Kerangka abu-abu saat data dimuat.
class Memuat extends StatelessWidget {
  const Memuat({super.key, this.tinggi = const [64, 116, 174]});

  final List<double> tinggi;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat',
    child: Column(
      children: [
        for (final t in tinggi)
          Container(
            height: t,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(color: context.w.isian, borderRadius: BorderRadius.circular(26)),
          ),
      ],
    ),
  );
}

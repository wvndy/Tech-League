import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../inti/tema.dart';
import 'ikon_data.dart';

class Ikon extends StatelessWidget {
  const Ikon(this.nama, {super.key, this.ukuran = 22, this.warna, this.tebal = 1.8});

  final String nama;
  final double ukuran, tebal;
  final Color? warna;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="$tebal" stroke-linecap="round" stroke-linejoin="round">${ikonJala[nama]!}</svg>',
    width: ukuran,
    height: ukuran,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(warna ?? context.w.tinta, BlendMode.srcIn),
  );
}

class LogoJala extends StatelessWidget {
  const LogoJala({super.key});

  @override
  Widget build(BuildContext context) {
    String hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    final aksen = hex(context.w.logo);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.string(
          '<svg viewBox="0 0 34 22" fill="none" stroke-width="2.4" stroke-linecap="round"><path d="M1 13h32" stroke="${hex(context.w.tinta)}"/>'
          '<path d="M12 13c2.6-5 6.2-7.6 9.6-7.6S27.5 8 30 11" stroke="$aksen"/><circle cx="12" cy="13" r="4.2" fill="$aksen"/></svg>',
          width: 34,
          height: 22,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 8),
        Text('JALA', style: Teks.t3.copyWith(fontWeight: FontWeight.w700, letterSpacing: .4)),
      ],
    );
  }
}

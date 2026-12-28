import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../inti/tema.dart';
import '../../komponen/ikon.dart';
import '../../komponen/tombol.dart';

/// Layar 01.
class LayarSplash extends StatelessWidget {
  const LayarSplash({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
    child: Scaffold(
      body: LayoutBuilder(
        builder: (context, ruang) => Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: ruang.maxHeight * .6,
              child: Image.asset('assets/gambar/pasar.jpg', fit: BoxFit.cover, semanticLabel: 'Lapak sayur di pasar'),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                constraints: BoxConstraints(maxHeight: ruang.maxHeight),
                decoration: BoxDecoration(
                  color: context.w.latar,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 28, 24, math.max(34, MediaQuery.paddingOf(context).bottom + 14)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LogoJala(),
                      const SizedBox(height: 18),
                      Semantics(header: true, child: const Text('Harga pangan yang bisa kamu periksa.', style: Teks.lt)),
                      const SizedBox(height: 10),
                      Text(
                        'Beli langsung dari petani dan nelayan. Setiap harga dibandingkan dengan acuan Bapanas.',
                        style: Teks.isi.copyWith(color: context.w.tinta2),
                      ),
                      const SizedBox(height: 22),
                      Tombol('Mulai', onTap: () => context.push('/peran')),
                      Center(child: Tautan('Sudah punya akun', onTap: () => context.push('/masuk'))),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

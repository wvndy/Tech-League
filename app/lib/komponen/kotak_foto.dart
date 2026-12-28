import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';
import 'tombol.dart';

/// Tempat foto yang diambil pengguna. Diketuk untuk mengambil atau mengulang.
class KotakFoto extends StatelessWidget {
  const KotakFoto(this.foto, {super.key, required this.judul, required this.onTap});

  final Uint8List? foto;
  final String judul;

  /// Kosong berarti fotonya sedang tidak bisa diganti.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Tekan(
        label: foto == null ? null : 'Foto barang. Ketuk untuk foto ulang',
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: foto != null
              ? Stack(
                  children: [
                    Image.memory(foto!, height: 210, width: double.infinity, fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true),
                    if (onTap != null)
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: ExcludeSemantics(
                          child: KacaJala(
                            radius: 20,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                              child: Text('Ambil ulang', style: Teks.sub.copyWith(fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ),
                  ],
                )
              : Container(
                  constraints: const BoxConstraints(minHeight: 170),
                  width: double.infinity,
                  color: w.isian,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8,
                    children: [
                      const Ikon('cam'),
                      Text(judul, style: Teks.hl, textAlign: TextAlign.center),
                      Text(
                        'Tekan untuk mengambil foto',
                        style: Teks.sub.copyWith(color: w.tinta2),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

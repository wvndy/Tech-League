import 'dart:async';

import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';
import 'tombol.dart';

/// Lembar kaca dari bawah layar.
Future<T?> bukaLembar<T>(BuildContext context, {required String judul, required List<Widget> Function(BuildContext) isi}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: context.w.tirai,
  elevation: 0,
  builder: (context) {
    final w = context.w;
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 0, 8, 8 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom),
      child: KacaJala(
        radius: 43,
        warna: w.lembar,
        warnaSolid: w.latar,
        tebal: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(color: w.isian2, borderRadius: BorderRadius.circular(3)),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Semantics(header: true, child: Text(judul, style: Teks.t2)),
                  ),
                  Tekan(
                    label: 'Tutup',
                    onTap: () => Navigator.pop(context),
                    child: const SizedBox.square(dimension: 44, child: Center(child: Ikon('close'))),
                  ),
                ],
              ),
              ...isi(context),
            ],
          ),
        ),
      ),
    );
  },
);

/// Pesan singkat di atas layar. Tetap tampil walau berpindah layar.
void tampilkanPesan(BuildContext context, String pesan) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final entri = OverlayEntry(
    builder: (context) => Positioned(
      top: MediaQuery.paddingOf(context).top + 58,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: context.w.navy,
            borderRadius: BorderRadius.circular(24),
            child: Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Text(
                  pesan,
                  style: Teks.sub.copyWith(color: context.w.diNavy, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entri);
  Timer(const Duration(milliseconds: 3000), entri.remove);
}

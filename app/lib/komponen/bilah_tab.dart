import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../inti/peran.dart';
import '../inti/sesi.dart';
import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';
import 'tombol.dart';

/// Tab bar kaca. Isinya tergantung peran yang sedang masuk. [lokasi] adalah rute tab yang aktif.
class BilahTab extends ConsumerWidget {
  const BilahTab({super.key, required this.lokasi});

  final String lokasi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peran = ref.watch(sesiProvider)?.peran;
    if (peran == null) return const SizedBox.shrink();
    final w = context.w;
    final tab = tabUntuk(peran);
    return Positioned(
      left: 16,
      right: 16,
      bottom: MediaQuery.paddingOf(context).bottom + 12,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: tab.length < 4 ? tab.length * 88.0 : double.infinity),
          child: KacaJala(
            radius: 31,
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    for (final t in tab)
                      Expanded(
                        child: Tekan(
                          onTap: () => context.go(t.rute),
                          terpilih: lokasi == t.rute,
                          child: Container(
                            height: 54,
                            decoration: BoxDecoration(color: lokasi == t.rute ? w.pil : null, borderRadius: BorderRadius.circular(27)),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 1,
                              children: [
                                if (t.ikon == 'spark')
                                  Container(
                                    width: 30,
                                    height: 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(color: w.utama, shape: BoxShape.circle),
                                    child: Ikon(t.ikon, ukuran: 19, warna: w.diUtama),
                                  )
                                else
                                  Ikon(t.ikon, ukuran: 25, warna: lokasi == t.rute ? w.utamaTinta : w.tinta2),
                                // Tetap satu baris di HP sempit atau huruf besar.
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(t.label, style: Teks.tab.copyWith(color: lokasi == t.rute ? w.utamaTinta : w.tinta2)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

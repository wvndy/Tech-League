import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/tombol.dart';

/// Layar 02.
class LayarPilihPeran extends ConsumerWidget {
  const LayarPilihPeran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final pilihan = ref.watch(peranPilihanProvider);
    return Halaman(
      judul: 'Kamu masuk sebagai apa?',
      keterangan: 'Satu akun untuk satu peran.',
      isi: [
        const SizedBox(height: 16),
        for (final p in Peran.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Tekan(
              terpilih: p == pilihan,
              onTap: () => ref.read(peranPilihanProvider.notifier).pilih(p),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                constraints: const BoxConstraints(minHeight: 68),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: p == pilihan ? w.utamaLembut : w.permukaan,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p == pilihan ? w.utama : w.garis, width: p == pilihan ? 2 : 1),
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Ikon(p.ikon),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.label, style: Teks.hl),
                          Text(p.keterangan, style: Teks.sub.copyWith(color: w.tinta2)),
                        ],
                      ),
                    ),
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p == pilihan ? w.utama : null,
                        border: p == pilihan ? null : Border.all(color: w.isian2, width: 1.5),
                      ),
                      child: p == pilihan ? Ikon('check', ukuran: 15, tebal: 3, warna: w.diUtama) : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
      dok: [Tombol('Lanjut sebagai ${pilihan.label}', kaca: true, onTap: () => context.push('/masuk'))],
    );
  }
}

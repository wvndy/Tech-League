import 'package:flutter/material.dart';

import '../../inti/tema.dart';
import '../../komponen/ikon.dart';
import 'model.dart';

/// Daftar tool yang dijalankan agen. [bekerja] menambah satu baris berputar selama model berpikir.
class DaftarLangkah extends StatelessWidget {
  const DaftarLangkah(this.langkah, {super.key, this.bekerja = false});

  final List<Langkah> langkah;
  final bool bekerja;

  @override
  Widget build(BuildContext context) {
    final berpikir = bekerja && !langkah.any((l) => l.status == 'berjalan');
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          for (final (i, l) in langkah.indexed) _Baris(l, terakhir: i == langkah.length - 1 && !berpikir),
          if (berpikir) const _Baris((id: 0, tool: '', judul: 'Agen sedang berpikir', ringkasan: null, status: 'berjalan'), terakhir: true),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.langkah, {required this.terakhir});

  final Langkah langkah;
  final bool terakhir;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final l = langkah;
    final (latar, isi) = switch (l.status) {
      'berjalan' => (w.utamaLembut, SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: w.utamaTinta)) as Widget),
      'selesai' => (w.utama, Ikon('check', ukuran: 14, tebal: 3, warna: w.diUtama)),
      _ => (
        w.kuning,
        Text(
          '!',
          style: Teks.sub.copyWith(color: w.diKuning, fontWeight: FontWeight.w700),
        ),
      ),
    };
    return MergeSemantics(
      child: Stack(
        children: [
          if (!terakhir) Positioned(left: 11, top: 25, bottom: 1, width: 2, child: ColoredBox(color: w.garis)),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: latar, shape: BoxShape.circle),
                  child: ExcludeSemantics(child: isi),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.judul, style: Teks.sub),
                      if (l.ringkasan != null) Text(l.ringkasan!, style: Teks.sub.copyWith(color: w.tinta2)),
                      if (l.tool.isNotEmpty) Text('${l.tool}()', style: Teks.kode.copyWith(color: w.tinta2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

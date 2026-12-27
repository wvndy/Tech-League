import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';
import 'tombol.dart';

/// Tombol kurang, jumlah, dan tambah.
class PengaturJumlah extends StatelessWidget {
  const PengaturJumlah({
    super.key,
    required this.teks,
    required this.nama,
    required this.onKurang,
    required this.onTambah,
    this.utama = false,
    this.kaca = false,
  });

  final String teks, nama;
  final VoidCallback? onKurang, onTambah;

  /// Warna utama, untuk di atas foto produk.
  final bool utama;

  /// Hanya untuk dok melayang.
  final bool kaca;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final tinta = utama ? w.diUtama : w.tinta;
    Widget tombol(String ikon, String label, VoidCallback? onTap) => Tekan(
      label: '$label $nama',
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: kaca ? 52 : 44,
        child: Center(child: Ikon(ikon, ukuran: 18, tebal: 2.2, warna: onTap == null ? tinta.withValues(alpha: .35) : tinta)),
      ),
    );
    final isi = Row(
      mainAxisSize: utama ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        tombol('minus', 'Kurangi', onKurang),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 46),
            child: Text(
              teks,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: tinta),
            ),
          ),
        ),
        tombol('plus', 'Tambah', onTambah),
      ],
    );
    if (kaca) return KacaJala(radius: 26, child: isi);
    return DecoratedBox(
      decoration: BoxDecoration(color: utama ? w.utama : w.isian, borderRadius: BorderRadius.circular(22)),
      child: isi,
    );
  }
}

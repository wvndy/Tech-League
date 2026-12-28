import 'package:flutter/material.dart';

import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';
import 'tombol.dart';

class GelembungSaya extends StatelessWidget {
  const GelembungSaya(this.teks, {super.key});

  final String teks;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Container(
      margin: const EdgeInsets.only(top: 18, left: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: context.w.utama,
        borderRadius: const BorderRadius.all(Radius.circular(22)).copyWith(bottomRight: const Radius.circular(6)),
      ),
      child: Text(teks, style: Teks.isi.copyWith(color: context.w.diUtama)),
    ),
  );
}

/// Gelembung lawan bicara, berpasangan dengan gelembung pengguna di sisi kanan.
class GelembungLawan extends StatelessWidget {
  const GelembungLawan(this.teks, {super.key});

  final String teks;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 12, right: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: context.w.permukaan,
          borderRadius: const BorderRadius.all(Radius.circular(22)).copyWith(bottomLeft: const Radius.circular(6)),
        ),
        child: Text(teks, style: Teks.isi),
      ),
    ),
  );
}

/// Kotak tulis kaca di atas tab bar, dengan pilihan jawaban di atasnya.
class KotakTulis extends StatelessWidget {
  const KotakTulis({super.key, required this.teks, required this.petunjuk, required this.onKirim, this.fokus = false, this.saran = const []});

  final TextEditingController teks;
  final bool fokus;
  final List<String> saran;
  final String petunjuk;
  final ValueChanged<String>? onKirim;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (saran.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              spacing: 8,
              children: [
                for (final s in saran)
                  Tekan(
                    onTap: onKirim == null ? null : () => onKirim!(s),
                    child: Container(
                      constraints: BoxConstraints(minHeight: 44, maxWidth: MediaQuery.sizeOf(context).width - 72),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: w.permukaan,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: w.garis),
                      ),
                      child: Text(s, style: Teks.sub.copyWith(fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
          ),
        KacaJala(
          radius: 26,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: teks,
                    autofocus: fokus,
                    enabled: onKirim != null,
                    maxLength: 500,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: onKirim,
                    style: Teks.isi.copyWith(color: w.tinta),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      counterText: '',
                      hintText: petunjuk,
                      hintStyle: Teks.isi.copyWith(color: w.tinta2),
                    ),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: teks,
                  builder: (context, isi, _) {
                    final aktif = onKirim != null && isi.text.trim().isNotEmpty;
                    return Tekan(
                      label: 'Kirim',
                      onTap: aktif ? () => onKirim!(isi.text) : null,
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: aktif ? w.utama : w.isian, shape: BoxShape.circle),
                        child: Ikon('send', warna: aktif ? w.diUtama : w.tinta2),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../inti/tema.dart';

class Kolom extends StatefulWidget {
  const Kolom({
    super.key,
    required this.label,
    required this.isi,
    this.galat,
    this.contoh,
    this.jenis,
    this.sandi = false,
    this.banyakBaris = false,
    this.maks,
    this.isiOtomatis,
    this.onSelesai,
  });

  final String label;
  final TextEditingController isi;
  final String? galat, contoh, isiOtomatis;
  final TextInputType? jenis;
  final bool sandi, banyakBaris;
  final int? maks;
  final VoidCallback? onSelesai;

  @override
  State<Kolom> createState() => _KolomState();
}

class _KolomState extends State<Kolom> {
  late final _fokus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _fokus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final k = widget;
    final warnaLabel = k.galat != null
        ? w.merah
        : _fokus.hasFocus
        ? w.utamaTinta
        : w.tinta2;
    // Seluruh kotak bisa diketuk, termasuk labelnya.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _fokus.requestFocus,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(k.label, style: Teks.foot.copyWith(color: warnaLabel)),
            ),
            Semantics(
              label: k.label,
              child: TextField(
                controller: k.isi,
                focusNode: _fokus,
                keyboardType: k.banyakBaris ? TextInputType.multiline : k.jenis,
                maxLength: k.maks,
                minLines: k.banyakBaris ? 3 : null,
                maxLines: k.banyakBaris ? 5 : 1,
                obscureText: k.sandi,
                autocorrect: false,
                enableSuggestions: !k.sandi,
                autofillHints: k.isiOtomatis == null ? null : [k.isiOtomatis!],
                textInputAction: k.banyakBaris
                    ? TextInputAction.newline
                    : k.onSelesai == null
                    ? TextInputAction.next
                    : TextInputAction.done,
                onSubmitted: k.onSelesai == null ? null : (_) => k.onSelesai!(),
                style: Teks.isi.copyWith(color: w.tinta),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: k.banyakBaris ? 2 : 4),
                  border: InputBorder.none,
                  counterText: '',
                  hintText: k.contoh,
                  hintStyle: Teks.isi.copyWith(color: w.tinta2),
                ),
              ),
            ),
            if (k.galat != null)
              Semantics(
                liveRegion: true,
                child: Text(k.galat!, style: Teks.foot.copyWith(color: w.merah)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pemeriksaan di HP hanya untuk kenyamanan. Server tetap memeriksa ulang.
abstract final class Periksa {
  static String? email(String v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim()) ? null : 'Format email belum benar';
  static String? hp(String v) => v.replaceAll(RegExp(r'\D'), '').length >= 10 ? null : 'Nomor minimal 10 angka';
  static String? sandi(String v) => v.length >= 8 ? null : 'Minimal 8 karakter';
  static String? nama(String v) => v.trim().length > 2 ? null : 'Isi nama lengkap';
}

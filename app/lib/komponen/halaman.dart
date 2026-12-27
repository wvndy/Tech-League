import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../inti/tema.dart';
import 'bilah_tab.dart';
import 'tombol.dart';

/// Kerangka semua layar: satu area scroll, navigasi kaca di atas, dan dok tombol di bawah.
class Halaman extends StatelessWidget {
  const Halaman({
    super.key,
    required this.judul,
    this.keterangan,
    required this.isi,
    this.dok = const [],
    this.akar = false,
    this.tab,
    this.aksi,
    this.sampul,
    this.onSegarkan,
    this.gulir,
    this.melayang,
  });

  final String judul;
  final String? keterangan;
  final List<Widget> isi, dok;

  /// Layar utama sebuah tab: judul besar, tanpa tombol kembali.
  final bool akar;
  final Future<void> Function()? onSegarkan;
  final ScrollController? gulir;

  /// Melayang tepat di atas tab bar, misalnya kotak tulis JALA AI.
  final Widget? melayang;

  /// Rute tab yang sedang aktif. Kosong berarti layar ini tanpa tab bar.
  final String? tab;

  /// Tombol kaca di kanan atas.
  final Widget? aksi;

  /// Foto selebar layar di atas isi.
  final Widget? sampul;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final aman = MediaQuery.paddingOf(context);
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final mengetik = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bawah = (melayang == null ? 0 : (mengetik ? 20 : 116)) + (dok.isEmpty ? 110.0 : 28.0 + dok.length * 60);

    final kepalaDanIsi = [
      Padding(
        padding: EdgeInsets.only(right: akar && aksi != null ? 60 : 0),
        child: Semantics(header: true, child: Text(judul, style: akar ? Teks.lt : Teks.t1)),
      ),
      if (keterangan != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(keterangan!, style: Teks.sub.copyWith(color: w.tinta2)),
        ),
      ...isi,
    ];

    Widget gulir = ListView(
      controller: this.gulir,
      physics: onSegarkan == null ? null : const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: sampul != null ? EdgeInsets.only(bottom: aman.bottom + bawah) : EdgeInsets.fromLTRB(20, aman.top + (akar ? 12 : 62), 20, aman.bottom + bawah),
      children: sampul == null
          ? kepalaDanIsi
          : [
              Stack(
                children: [
                  SizedBox(height: 330, width: double.infinity, child: sampul),
                  Container(
                    margin: const EdgeInsets.only(top: 298),
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    decoration: BoxDecoration(
                      color: w.latar,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Dibaca per bagian oleh pembaca layar, bukan satu blok panjang.
                        for (final anak in kepalaDanIsi) Semantics(container: true, child: anak),
                      ],
                    ),
                  ),
                ],
              ),
            ],
    );
    if (onSegarkan != null) gulir = RefreshIndicator(onRefresh: onSegarkan!, edgeOffset: aman.top, child: gulir);

    return AnnotatedRegion(
      value: (gelap ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Stack(
          children: [
            gulir,
            // Status bar tetap terbaca saat isi digulir ke belakangnya.
            if (sampul == null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: aman.top,
                child: ColoredBox(color: w.latar),
              ),
            if (!akar)
              Positioned(
                top: aman.top + 6,
                left: 16,
                child: TombolBulat('back', label: 'Kembali', onTap: () => context.canPop() ? context.pop() : context.go('/')),
              ),
            if (aksi != null) Positioned(top: aman.top + 6, right: 16, child: aksi!),
            // Saat papan ketik terbuka, tab bar disembunyikan supaya isi tetap terlihat.
            if (tab != null && !(melayang != null && mengetik)) BilahTab(lokasi: tab!),
            if (melayang != null) Positioned(left: 16, right: 16, bottom: mengetik ? 12 : aman.bottom + 84, child: melayang!),
            if (dok.isNotEmpty)
              Positioned(
                left: 20,
                right: 20,
                bottom: aman.bottom + 16,
                child: Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: dok),
              ),
          ],
        ),
      ),
    );
  }
}

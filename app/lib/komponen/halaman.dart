import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../inti/tema.dart';
import 'bilah_tab.dart';
import 'kaca.dart';
import 'tombol.dart';

/// Kerangka semua layar: satu area scroll, navigasi kaca di atas, dan dok tombol di bawah.
class Halaman extends StatefulWidget {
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
    this.bilah,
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

  /// Bilah tambahan di atas tab bar, misalnya ringkasan keranjang.
  /// Selama ada, tab bar mengecil saat halaman digulir ke bawah.
  final Widget? bilah;

  /// Rute tab yang sedang aktif. Kosong berarti layar ini tanpa tab bar.
  final String? tab;

  /// Tombol kaca di kanan atas.
  final Widget? aksi;

  /// Foto selebar layar di atas isi.
  final Widget? sampul;

  @override
  State<Halaman> createState() => _HalamanState();
}

class _HalamanState extends State<Halaman> {
  /// Sudah digulir sedikit, sudah melewati judul besar, dan tab bar sedang kecil.
  bool _tergulir = false, _lewatJudul = false, _kecil = false;
  double _terakhir = 0;

  bool _digulir(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final y = n.metrics.pixels;
    final hero = widget.sampul != null;
    final selisih = y - _terakhir;
    var kecil = _kecil;
    if (widget.bilah == null || y < 60) {
      kecil = false;
    } else if (selisih > 6 && y > 120) {
      kecil = true;
    } else if (selisih < -10) {
      kecil = false;
    }
    if (selisih.abs() > 6 || y < 60) _terakhir = y;
    final tergulir = y > (hero ? 290 : 4);
    final lewat = y > (hero ? 300 : 44) && widget.melayang == null;
    if (tergulir != _tergulir || lewat != _lewatJudul || kecil != _kecil) {
      setState(() {
        _tergulir = tergulir;
        _lewatJudul = lewat;
        _kecil = kecil;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final Halaman(:judul, :keterangan, :isi, :dok, :akar, :tab, :aksi, :sampul, :onSegarkan, :melayang, :bilah) = widget;
    final w = context.w;
    final kecil = _kecil && bilah != null;
    final aman = MediaQuery.paddingOf(context);
    final alas = alasBawah(context);
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final mengetik = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bawah = (melayang == null ? 0 : (mengetik ? 20 : 116)) + (bilah == null ? 0 : 60) + (dok.isEmpty ? 96.0 : 14.0 + dok.length * 62);

    final kepalaDanIsi = [
      // Di layar utama judul sejajar dengan tombol kanan atas.
      if (akar)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: EdgeInsets.only(right: aksi != null ? 104 : 0),
            child: Align(alignment: Alignment.centerLeft, child: _Judul(judul, Teks.lt)),
          ),
        )
      else
        _Judul(judul, Teks.t1),
      if (keterangan != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(keterangan, style: Teks.sub.copyWith(color: w.tinta2)),
        ),
      ...isi,
    ];

    Widget gulir = ListView(
      controller: widget.gulir,
      physics: onSegarkan == null ? null : const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: sampul != null ? EdgeInsets.only(bottom: alas + bawah) : EdgeInsets.fromLTRB(20, aman.top + (akar ? 6 : 58), 20, alas + bawah),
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
    if (onSegarkan != null) gulir = RefreshIndicator(onRefresh: onSegarkan, edgeOffset: aman.top, child: gulir);

    return AnnotatedRegion(
      value: (gelap ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Stack(
          children: [
            NotificationListener<ScrollNotification>(onNotification: _digulir, child: gulir),
            // Isi memudar saat lewat di bawah status bar dan di balik tab bar.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: aman.top + 72,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _tergulir ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: _Pudar(w.latar, atas: true),
                ),
              ),
            ),
            if (tab != null || dok.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: alas + (dok.isEmpty ? 70 : 52 + dok.length * 62),
                child: IgnorePointer(
                  child: _Pudar(w.latar, atas: false),
                ),
              ),
            if (!akar)
              Positioned(
                top: aman.top + 4,
                left: 16,
                child: TombolBulat('back', label: 'Kembali', onTap: () => context.canPop() ? context.pop() : context.go('/')),
              ),
            // Judul kecil di tengah setelah judul besar lewat.
            Positioned(
              top: aman.top + 8,
              left: 76,
              right: 76,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _lewatJudul ? _JudulKecil(judul.replaceAll('\n', ' ')) : const SizedBox(height: 36),
                    ),
                  ),
                ),
              ),
            ),
            if (aksi != null) Positioned(top: aman.top + 4, right: 16, child: aksi),
            // Saat papan ketik terbuka, tab bar disembunyikan supaya isi tetap terlihat.
            if (tab != null && !(melayang != null && mengetik)) BilahTab(lokasi: tab, kecil: kecil, onBesarkan: () => setState(() => _kecil = false)),
            if (bilah != null)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 420),
                curve: const Cubic(.3, 1.2, .5, 1),
                left: kecil ? 88 : 16,
                right: 16,
                bottom: alas + (kecil ? 0 : 70),
                height: kecil ? 62 : 52,
                child: bilah,
              ),
            if (melayang != null) Positioned(left: 16, right: 16, bottom: mengetik ? 12 : alas + (tab == null ? 0 : 70), child: melayang),
            if (dok.isNotEmpty)
              Positioned(
                left: 20,
                right: 20,
                bottom: alas + 8,
                child: Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: dok),
              ),
          ],
        ),
      ),
    );
  }
}

/// Judul layar. Kalau lebih dari satu baris, panjang barisnya diseimbangkan
/// (text-wrap: balance di JALA UI) supaya tidak tersisa satu kata di bawah.
class _Judul extends StatelessWidget {
  const _Judul(this.teks, this.gaya);

  final String teks;
  final TextStyle gaya;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: LayoutBuilder(
      builder: (context, batas) {
        final pelukis = TextPainter(
          text: TextSpan(text: teks, style: DefaultTextStyle.of(context).style.merge(gaya)),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: batas.maxWidth);
        final baris = pelukis.computeLineMetrics().length;
        // Cari lebar tersempit yang jumlah barisnya masih sama.
        // Tidak pernah lebih sempit dari kata terpanjang, supaya kata tidak terpotong.
        var sempit = pelukis.minIntrinsicWidth, lebar = batas.maxWidth;
        while (baris > 1 && lebar - sempit > 1) {
          final tengah = (sempit + lebar) / 2;
          pelukis.layout(maxWidth: tengah);
          if (pelukis.computeLineMetrics().length > baris) {
            sempit = tengah;
          } else {
            lebar = tengah;
          }
        }
        pelukis.dispose();
        // Align perlu: daftar memaksa anaknya selebar layar.
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: baris > 1 ? lebar : null,
            child: Text(teks, style: gaya),
          ),
        );
      },
    ),
  );
}

class _Pudar extends StatelessWidget {
  const _Pudar(this.warna, {required this.atas});

  final Color warna;
  final bool atas;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: atas ? Alignment.topCenter : Alignment.bottomCenter,
        end: atas ? Alignment.bottomCenter : Alignment.topCenter,
        colors: [warna, warna, warna.withValues(alpha: 0)],
        stops: atas ? const [0, .76, 1] : const [0, .76, 1],
      ),
    ),
  );
}

class _JudulKecil extends StatelessWidget {
  const _JudulKecil(this.judul);

  final String judul;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 168),
    child: KacaJala(
      radius: 18,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          widthFactor: 1,
          child: Text(judul, maxLines: 1, overflow: TextOverflow.ellipsis, style: Teks.sub.copyWith(fontWeight: FontWeight.w600)),
        ),
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import '../inti/format.dart';
import '../inti/tema.dart';
import 'ikon.dart';
import 'kaca.dart';
import 'tombol.dart';

/// Kartu solid berisi baris dengan garis pemisah.
class Grup extends StatelessWidget {
  const Grup({super.key, required this.anak});

  final List<Widget> anak;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Material(
      color: context.w.permukaan,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, a) in anak.indexed)
            ..._potongan(
              a,
              sebelum: i > 0 ? anak[i - 1] : null,
              sesudah: i + 1 < anak.length ? anak[i + 1] : null,
              garis: Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: context.w.garis),
            ),
        ],
      ),
    ),
  );

  /// Baris [Rincian] yang berurutan menyatu tanpa garis, seperti struk.
  /// Garis hanya muncul di atas baris total.
  static List<Widget> _potongan(Widget a, {Widget? sebelum, Widget? sesudah, required Widget garis}) {
    final rincian = a is Rincian, menyambung = rincian && sebelum is Rincian;
    return [
      if (sebelum != null && !menyambung) garis,
      if (rincian && !menyambung) const SizedBox(height: 14),
      if (menyambung && a.tebal) ...[const SizedBox(height: 6), garis, const SizedBox(height: 6)],
      a,
      if (rincian && sesudah is! Rincian) const SizedBox(height: 14),
    ];
  }
}

class Baris extends StatelessWidget {
  const Baris({super.key, required this.judul, this.ikon, this.inisial, this.depan, this.keterangan, this.bawah, this.kanan, this.onTap, this.panah = true});

  final String judul;

  /// [inisial] diisi nama untuk menampilkan avatar dua huruf.
  final String? ikon, inisial, keterangan;
  final bool panah;

  /// [depan] untuk foto di kiri, [bawah] untuk isi tambahan di bawah keterangan.
  final Widget? depan, bawah, kanan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final isi = Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          if (ikon != null) Ikon(ikon!, warna: w.utamaTinta),
          if (inisial != null) Avatar(inisial!),
          ?depan,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: Teks.hl),
                if (keterangan != null) Text(keterangan!, style: Teks.sub.copyWith(color: w.tinta2)),
                ?bawah,
              ],
            ),
          ),
          if (kanan != null) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: kanan!),
          if (onTap != null && panah) Ikon('chev', ukuran: 15, warna: w.tinta2),
        ],
      ),
    );
    if (onTap == null) return isi;
    return Semantics(
      container: true,
      button: true,
      child: InkWell(onTap: onTap, highlightColor: w.isian, child: isi),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.nama, {super.key, this.ukuran = 44});

  final String nama;
  final double ukuran;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: ukuran / 2,
    backgroundColor: context.w.navy,
    child: ExcludeSemantics(
      child: Text(
        inisialNama(nama),
        style: (ukuran > 50 ? Teks.t2 : Teks.sub).copyWith(color: context.w.diNavy, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class BarisSakelar extends StatelessWidget {
  const BarisSakelar({super.key, required this.ikon, required this.judul, required this.keterangan, required this.nyala, required this.onUbah});

  final String ikon, judul, keterangan;
  final bool nyala;
  final ValueChanged<bool> onUbah;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    // Seluruh baris bisa diketuk, bukan hanya sakelarnya.
    return MergeSemantics(
      child: Semantics(
        toggled: nyala,
        child: InkWell(
          onTap: () => onUbah(!nyala),
          highlightColor: w.isian,
          child: Baris(
            ikon: ikon,
            judul: judul,
            keterangan: keterangan,
            kanan: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 64,
              height: 28,
              padding: const EdgeInsets.all(2),
              alignment: nyala ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(color: nyala ? w.utama : w.isian2, borderRadius: BorderRadius.circular(14)),
              child: Container(
                width: 38,
                height: 24,
                decoration: BoxDecoration(color: w.kenop, borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pilihan bersebelahan, misalnya Email atau Nomor HP.
class Segmen<T> extends StatelessWidget {
  const Segmen({super.key, required this.pilihan, required this.terpilih, required this.onPilih});

  final Map<T, String> pilihan;
  final T terpilih;
  final ValueChanged<T> onPilih;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final banyak = pilihan.length;
    final ke = pilihan.keys.toList().indexOf(terpilih);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(color: w.isian, borderRadius: BorderRadius.circular(22)),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Jempol kaca yang bergeser ke pilihan aktif.
          if (ke >= 0)
            Positioned.fill(
              left: 3,
              top: 3,
              right: 3,
              bottom: 3,
              child: AnimatedAlign(
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 420),
                curve: const Cubic(.3, 1.35, .5, 1),
                alignment: Alignment(banyak < 2 ? 0 : -1 + 2 * ke / (banyak - 1), 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / banyak,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: w.permukaan,
                      borderRadius: BorderRadius.circular(19),
                      boxShadow: [BoxShadow(color: w.bayangan, blurRadius: 10, offset: const Offset(0, 3))],
                    ),
                    child: CustomPaint(foregroundPainter: KilauKaca(19, w.kacaTepi, w.kacaRendah)),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              for (final p in pilihan.entries)
                Expanded(
                  child: Tekan(
                    onTap: () => onPilih(p.key),
                    terpilih: p.key == terpilih,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      child: Text(
                        p.value,
                        style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: p.key == terpilih ? w.tinta : w.tinta2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class Petunjuk extends StatelessWidget {
  const Petunjuk(this.ikon, this.teks, {super.key});

  final String ikon, teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Ikon(ikon, ukuran: 20, warna: context.w.utamaTinta),
        Expanded(
          child: Text(teks, style: Teks.sub.copyWith(color: context.w.tinta2)),
        ),
      ],
    ),
  );
}

/// Kotak peringatan untuk galat yang tidak terikat satu kolom.
class KotakGalat extends StatelessWidget {
  const KotakGalat(this.pesan, {super.key});

  final String pesan;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: context.w.merahLembut, borderRadius: BorderRadius.circular(20)),
      child: Text(pesan, style: Teks.sub.copyWith(color: context.w.merah)),
    ),
  );
}

/// Satu pilihan besar dengan tanda bulat di kanan.
class Pilihan extends StatelessWidget {
  const Pilihan({super.key, required this.judul, required this.terpilih, required this.onTap, this.ikon, this.keterangan});

  final String judul;
  final String? ikon, keterangan;
  final bool terpilih;

  /// Kosong berarti pilihan ini sedang tidak bisa dipakai.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Tekan(
        terpilih: terpilih,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: BoxConstraints(minHeight: keterangan == null ? 60 : 68),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: terpilih ? w.utamaLembut : w.permukaan,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: terpilih ? w.utama : w.garis, width: terpilih ? 2 : 1),
          ),
          child: Row(
            spacing: 12,
            children: [
              if (ikon != null) Ikon(ikon!),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul, style: Teks.hl.copyWith(color: onTap == null ? w.tinta2 : null)),
                    if (keterangan != null) Text(keterangan!, style: Teks.sub.copyWith(color: w.tinta2)),
                  ],
                ),
              ),
              TandaPilih(terpilih),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tanda bulat untuk satu pilihan dari beberapa.
class TandaPilih extends StatelessWidget {
  const TandaPilih(this.terpilih, {super.key});

  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: terpilih ? w.utama : null,
        border: terpilih ? null : Border.all(color: w.isian2, width: 1.5),
      ),
      child: terpilih ? Ikon('check', ukuran: 15, tebal: 3, warna: w.diUtama) : null,
    );
  }
}

/// Judul bagian dengan tautan di kanan.
class JudulBagian extends StatelessWidget {
  const JudulBagian(this.judul, {super.key, this.tautan, this.onTap});

  final String judul;
  final String? tautan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 30, bottom: 6),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(judul, style: Teks.t2)),
          ),
          if (tautan != null) Tautan(tautan!, onTap: onTap),
        ],
      ),
    ),
  );
}

/// Fakta dua kolom: angka besar di atas, keterangan di bawah.
class Fakta extends StatelessWidget {
  const Fakta(this.isi, {super.key});

  final List<(String, String)> isi;

  @override
  Widget build(BuildContext context) {
    final garis = BorderSide(color: context.w.garis);
    return Container(
      margin: const EdgeInsets.only(top: 18),
      decoration: BoxDecoration(border: Border(top: garis)),
      child: Column(
        children: [
          for (var i = 0; i < isi.length; i += 2)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(border: Border(bottom: garis)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  for (final (atas, bawah) in isi.skip(i).take(2))
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(atas, style: Teks.t3),
                          Text(bawah, style: Teks.foot.copyWith(color: context.w.tinta2)),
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

/// Baris rincian biaya: label di kiri, angka di kanan.
class Rincian extends StatelessWidget {
  const Rincian(this.label, this.nilai, {super.key, this.tebal = false, this.warna});

  final String label, nilai;
  final bool tebal;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    final total = Teks.hl.copyWith(fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(
        spacing: 16,
        children: [
          Expanded(
            child: Text(label, style: tebal ? total : Teks.sub.copyWith(color: context.w.tinta2)),
          ),
          Text(
            nilai,
            style: (tebal ? total : Teks.sub).copyWith(color: warna, fontWeight: warna == null ? null : FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

enum GayaLabel { utama, kuning, merah, redup }

/// Label status kecil di kanan baris.
class Label extends StatelessWidget {
  const Label(this.teks, {super.key, this.gaya = GayaLabel.utama});

  final String teks;
  final GayaLabel gaya;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final (latar, tinta) = switch (gaya) {
      GayaLabel.utama => (w.utamaLembut, w.utamaTinta),
      GayaLabel.kuning => (w.kuningLembut, w.kuningTinta),
      GayaLabel.merah => (w.merahLembut, w.merah),
      GayaLabel.redup => (w.isian, w.tinta2),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(11)),
      child: Text(
        teks,
        style: Teks.foot.copyWith(color: tinta, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Pilihan berbentuk keping yang bisa digeser ke samping.
class Keping<T> extends StatelessWidget {
  const Keping({super.key, required this.pilihan, required this.terpilih, required this.onPilih, this.bungkus = false});

  final Map<T, String> pilihan;
  final T terpilih;
  final ValueChanged<T> onPilih;

  /// Benar untuk formulir: semua pilihan langsung terlihat, turun ke baris berikutnya.
  final bool bungkus;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final keping = [
      for (final s in pilihan.entries)
        Tekan(
          terpilih: s.key == terpilih,
          onTap: () => onPilih(s.key),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: s.key == terpilih ? w.navy : w.permukaan,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: s.key == terpilih ? w.navy : w.garis),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                s.value,
                style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: s.key == terpilih ? w.diNavy : w.tinta),
              ),
            ),
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: bungkus
          ? Wrap(spacing: 8, runSpacing: 8, children: keping)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(spacing: 8, children: keping),
            ),
    );
  }
}

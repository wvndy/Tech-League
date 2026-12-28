import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/ikon.dart';
import '../../komponen/kaca.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/pengatur_jumlah.dart';
import '../../komponen/tombol.dart';
import 'data.dart';
import 'model.dart';

String pesanGalat(Object galat) => galat is GalatApi ? galat.kolom('jumlah') ?? galat.pesan : 'Terjadi kesalahan di aplikasi.';

/// Memuat, gagal, atau isi. Isi lama tetap tampil selama data disegarkan.
List<Widget> tampilkan<T>(
  AsyncValue<T> data, {
  required List<Widget> Function(T) isi,
  required VoidCallback onCobaLagi,
  List<double> tinggi = const [64, 116, 174],
}) => switch (data) {
  AsyncValue(:final value?) => isi(value),
  AsyncValue(:final error?) => [Keadaan.gagal(pesanGalat(error), onCobaLagi: onCobaLagi)],
  _ => [Memuat(tinggi: tinggi)],
};

Future<void> ubahKeranjang(BuildContext context, WidgetRef ref, Produk produk, double jumlah, {String? pesan}) async {
  if (!ref.read(keranjangProvider).hasValue) {
    ref.invalidate(keranjangProvider);
    return tampilkanPesan(context, 'Keranjang belum termuat. Coba lagi sebentar.');
  }
  try {
    await ref.read(keranjangProvider.notifier).ubah(produk.id, jumlah);
    if (pesan != null && context.mounted) tampilkanPesan(context, pesan);
  } on GalatApi catch (e) {
    if (context.mounted) tampilkanPesan(context, pesanGalat(e));
  }
}

/// Tombol keranjang di kanan atas, dengan jumlah jenis barang.
class TombolKeranjang extends ConsumerWidget {
  const TombolKeranjang({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isi = ref.watch(keranjangProvider.select((k) => k.value?.item.length ?? 0));
    return Stack(
      children: [
        TombolBulat('cart', label: isi == 0 ? 'Keranjang' : 'Keranjang, $isi barang', onTap: () => context.push('/keranjang')),
        if (isi > 0)
          Positioned(
            top: 4,
            right: 3,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 17),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(color: context.w.kuning, borderRadius: BorderRadius.circular(9)),
                  child: Text(
                    '$isi',
                    textAlign: TextAlign.center,
                    style: Teks.tab.copyWith(color: context.w.diKuning, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class FotoProduk extends StatelessWidget {
  FotoProduk(Produk produk, {super.key, this.ukuran}) : foto = produk.foto, kategori = produk.kategori;

  const FotoProduk.dari({super.key, required this.foto, required this.kategori, this.ukuran});

  final String? foto;
  final String kategori;
  final double? ukuran;

  @override
  Widget build(BuildContext context) {
    final kosong = ColoredBox(
      color: context.w.isian,
      child: Center(child: Ikon(kategori == 'ikan' ? 'fish' : 'leaf', warna: context.w.tinta2)),
    );
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: foto == null
          ? kosong
          : Image.network(
              foto!,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => kosong,
              frameBuilder: (context, gambar, bingkai, _) => bingkai == null ? ColoredBox(color: context.w.isian) : gambar,
            ),
    );
  }
}

class KartuProduk extends ConsumerWidget {
  const KartuProduk(this.produk, {super.key});

  final Produk produk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final p = produk;
    final jumlah = ref.watch(keranjangProvider.select((k) => k.value?.jumlah(p.id) ?? 0));
    final kaki = Teks.foot.copyWith(color: w.tinta2);
    void ubah(double j) => ubahKeranjang(context, ref, p, j);

    return LayoutBuilder(
      builder: (context, ruang) => Stack(
        children: [
          Tekan(
            label: [
              p.nama,
              '${rupiah(p.harga)} per ${p.satuan}',
              if (p.acuan != null) GarisAcuan.banding(p.harga, p.acuan!.harga),
              p.penjual.nama,
              p.panen,
            ].join(', '),
            onTap: () => context.push('/produk/${p.id}'),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: ruang.maxWidth,
                    width: ruang.maxWidth,
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: jumlah > 0 ? Border.all(color: w.utama, width: 2) : null,
                    ),
                    child: ClipRRect(borderRadius: BorderRadius.circular(22), child: FotoProduk(p)),
                  ),
                  const SizedBox(height: 9),
                  Text(p.nama, style: Teks.sub.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      text: rupiah(p.harga),
                      style: Teks.hl.copyWith(fontWeight: FontWeight.w700),
                      children: [TextSpan(text: '/${p.satuan}', style: kaki)],
                    ),
                  ),
                  if (p.acuan != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 5, bottom: 3),
                      child: GarisAcuan(harga: p.harga, acuan: p.acuan!.harga),
                    )
                  else
                    Text('Belum ada harga acuan', style: kaki),
                  Text(p.penjual.nama, style: kaki),
                  Text(p.panen, style: kaki),
                ],
              ),
            ),
          ),
          Positioned(
            left: 7,
            right: 7,
            top: ruang.maxWidth - 51,
            child: jumlah > 0
                ? PengaturJumlah(
                    utama: true,
                    nama: p.nama,
                    teks: '${angka(jumlah)} ${p.satuan}',
                    onKurang: () => ubah(jumlah > 1 ? jumlah - 1 : 0),
                    onTambah: jumlah + 1 > p.stok ? null : () => ubah(jumlah + 1),
                  )
                : Align(
                    alignment: Alignment.centerRight,
                    child: Tekan(
                      label: 'Tambah ${p.nama} dari ${p.penjual.nama} ke keranjang',
                      onTap: () => ubah(1),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: w.permukaan,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: w.bayangan, blurRadius: 12, offset: const Offset(0, 3))],
                        ),
                        child: Ikon('plus', warna: w.utamaTinta),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Dua kolom kartu produk.
class KisiProduk extends StatelessWidget {
  const KisiProduk(this.produk, {super.key});

  final List<Produk> produk;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: LayoutBuilder(
      builder: (context, ruang) => Wrap(
        spacing: 14,
        runSpacing: 24,
        children: [for (final p in produk) SizedBox(width: ((ruang.maxWidth - 14) / 2).floorToDouble(), child: KartuProduk(p))],
      ),
    ),
  );
}

/// Deretan kartu yang digeser ke samping sampai tepi layar.
class RakProduk extends StatelessWidget {
  const RakProduk(this.produk, {super.key});

  final List<Produk> produk;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [for (final p in produk) SizedBox(width: 158, child: KartuProduk(p))],
    ),
  );
}

/// Sumber dan tanggal harga acuan. Wajib ada di layar yang menampilkan garis acuan.
/// Harga resmi dan harga contoh bisa tampil bersama, jadi setiap sumber ditulis beserta barangnya.
class SumberAcuan extends StatelessWidget {
  SumberAcuan(Iterable<Produk> produk, {super.key, this.garis = true}) : _sumber = _kelompok(produk);

  SumberAcuan.dari(Acuan acuan, {super.key}) : garis = true, _sumber = {(acuan.sumber, acuan.tanggal): const {}};

  /// Salah jika layarnya menyebut acuan tanpa menggambar garisnya.
  final bool garis;
  final Map<(String, String), Set<String>> _sumber;

  static Map<(String, String), Set<String>> _kelompok(Iterable<Produk> produk) {
    final hasil = <(String, String), Set<String>>{};
    for (final p in produk) {
      if (p.acuan case final a?) hasil.putIfAbsent((a.sumber, a.tanggal), () => {}).add(p.nama);
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    if (_sumber.isEmpty) return const SizedBox.shrink();
    final awal = garis ? 'Tanda tegak pada garis adalah harga acuan' : 'Harga acuan';
    final (sumber, tanggal) = _sumber.keys.first;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(
        _sumber.length == 1
            ? '$awal per $tanggal. Sumber: $sumber.'
            : ['$awal.', for (final MapEntry(key: (s, t), value: nama) in _sumber.entries) '${nama.join(', ')}: $s, $t.'].join('\n'),
        style: Teks.foot.copyWith(color: context.w.tinta2),
      ),
    );
  }
}

/// Ringkasan keranjang di atas tab bar. Muncul hanya kalau keranjang berisi.
class BilahKeranjang extends ConsumerWidget {
  const BilahKeranjang({super.key});

  /// Kosong berarti tidak ada bilah, supaya halaman tidak memberi ruang untuknya.
  static Widget? untuk(WidgetRef ref) => ref.watch(keranjangProvider.select((k) => k.value?.item.isNotEmpty ?? false)) ? const BilahKeranjang() : null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isi = ref.watch(keranjangProvider).value;
    if (isi == null) return const SizedBox.shrink();
    final w = context.w;
    return KacaJala(
      radius: 31,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 4, 4),
        child: Row(
          spacing: 10,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rupiah(isi.subtotal), style: Teks.hl),
                    Text('${isi.item.length} produk', style: Teks.foot.copyWith(color: w.tinta2)),
                  ],
                ),
              ),
            ),
            Tekan(
              onTap: () => context.push('/keranjang'),
              child: SizedBox(
                height: 44,
                child: Center(
                  widthFactor: 1,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: w.utama, borderRadius: BorderRadius.circular(18)),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'Keranjang',
                        style: Teks.sub.copyWith(color: w.diUtama, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

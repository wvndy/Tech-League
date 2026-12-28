import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/ikon.dart';
import '../../komponen/pengatur_jumlah.dart';
import '../../komponen/tombol.dart';
import '../belanja/data.dart';
import '../belanja/model.dart';
import '../belanja/produk_ui.dart';

const _judul = {'ikan': 'Ikan', 'sayur': 'Sayur', 'pokok': 'Bahan pokok'};

/// Barang yang ditemukan agen, dikelompokkan per jenis, dengan keranjang di baris yang sama.
class DaftarBarang extends ConsumerWidget {
  const DaftarBarang(this.produk, {super.key});

  final List<Produk> produk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keranjang = ref.watch(keranjangProvider).value;
    final jenis = <String, List<Produk>>{};
    for (final p in produk) {
      jenis.putIfAbsent(p.kategori, () => []).add(p);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: k, value: daftar) in jenis.entries) ...[
          if (jenis.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 16, left: 4),
              child: Semantics(header: true, child: Text(_judul[k] ?? k, style: Teks.t3)),
            ),
          Grup(anak: [for (final p in daftar) _Barang(p)]),
        ],
        SumberAcuan(produk),
        if (keranjang != null && keranjang.item.isNotEmpty) _Ringkas(keranjang),
      ],
    );
  }
}

class _Barang extends ConsumerWidget {
  const _Barang(this.produk);

  final Produk produk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = produk;
    final w = context.w;
    final jumlah = ref.watch(keranjangProvider.select((k) => k.value?.jumlah(p.id) ?? 0));
    final redup = Teks.foot.copyWith(color: w.tinta2);
    void ubah(double j) => ubahKeranjang(context, ref, p, j);

    return InkWell(
      onTap: () => context.push('/produk/${p.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 12,
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(15), child: FotoProduk(p, ukuran: 56)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.nama, style: Teks.hl),
                      Text('${p.penjual.nama} · stok ${angka(p.stok)} ${p.satuan}', style: redup),
                      Text.rich(
                        TextSpan(
                          text: rupiah(p.harga),
                          style: Teks.sub.copyWith(fontWeight: FontWeight.w700),
                          children: [TextSpan(text: '/${p.satuan}', style: redup)],
                        ),
                      ),
                      if (p.acuan case final acuan?)
                        Padding(
                          padding: const EdgeInsets.only(top: 5, bottom: 3),
                          child: GarisAcuan(harga: p.harga, acuan: acuan.harga),
                        )
                      else
                        Text('Belum ada harga acuan', style: redup),
                    ],
                  ),
                ),
                if (jumlah == 0)
                  Tekan(
                    label: 'Tambah ${p.nama} dari ${p.penjual.nama} ke keranjang',
                    onTap: () => ubah(1),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: w.isian, shape: BoxShape.circle),
                      child: Ikon('plus', warna: w.utamaTinta),
                    ),
                  ),
              ],
            ),
            if (jumlah > 0)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: PengaturJumlah(
                    utama: false,
                    nama: p.nama,
                    teks: '${angka(jumlah)} ${p.satuan}',
                    onKurang: () => ubah(jumlah > 1 ? jumlah - 1 : 0),
                    onTambah: jumlah + 1 > p.stok ? null : () => ubah(jumlah + 1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Ringkas extends StatelessWidget {
  const _Ringkas(this.keranjang);

  final Keranjang keranjang;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Grup(
      anak: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            spacing: 12,
            children: [
              Ikon('cart', warna: w.utamaTinta),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rupiah(keranjang.subtotal), style: Teks.hl),
                    Text('${keranjang.item.length} barang di keranjang', style: Teks.foot.copyWith(color: w.tinta2)),
                  ],
                ),
              ),
              Tekan(
                onTap: () => context.push('/keranjang'),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(color: w.utama, borderRadius: BorderRadius.circular(22)),
                  child: Text(
                    'Lihat keranjang',
                    style: Teks.sub.copyWith(color: w.diUtama, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

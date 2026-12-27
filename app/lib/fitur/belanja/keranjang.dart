import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/pengatur_jumlah.dart';
import '../../komponen/tombol.dart';
import 'data.dart';
import 'model.dart';
import 'produk_ui.dart';

/// Layar 19.
class LayarKeranjang extends ConsumerWidget {
  const LayarKeranjang({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(keranjangProvider);
    final perPenjual = <PenjualRingkas, List<ItemKeranjang>>{};
    for (final i in data.value?.item ?? const <ItemKeranjang>[]) {
      perPenjual.putIfAbsent(i.produk.penjual, () => []).add(i);
    }
    return Halaman(
      judul: 'Keranjang',
      keterangan: perPenjual.isEmpty ? null : '${perPenjual.length} penjual, satu kali bayar.',
      dok: [
        if (data.value case final k? when k.item.isNotEmpty)
          // Menunggu sampai jumlah terakhir tersimpan dan semua barang masih tersedia.
          Tombol(
            'Checkout ${rupiah(k.subtotal)}',
            kaca: true,
            onTap: k.tujuan.isEmpty && k.item.every((i) => i.masalah == null) ? () => context.push('/checkout') : null,
          ),
      ],
      onSegarkan: () => ref.refresh(keranjangProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(keranjangProvider),
        isi: (k) => k.item.isEmpty
            ? [
                Keadaan(
                  ikon: 'cart',
                  judul: 'Keranjang masih kosong',
                  keterangan: 'Tekan tanda tambah di foto produk.',
                  tombol: 'Lihat katalog',
                  onTap: () => context.go('/katalog'),
                ),
              ]
            : [
                for (final MapEntry(key: penjual, value: item) in perPenjual.entries) ...[
                  const SizedBox(height: 22),
                  Semantics(header: true, child: Text(penjual.nama, style: Teks.t3)),
                  Grup(anak: [for (final i in item) _Barang(i, k.jumlah(i.produk.id))]),
                ],
                const SizedBox(height: 10),
                Grup(
                  anak: [
                    if (k.hemat > 0) Rincian('Hemat dari acuan', rupiah(k.hemat), warna: context.w.hijau),
                    Rincian('Subtotal', rupiah(k.subtotal), tebal: true),
                  ],
                ),
                const Petunjuk('tag', 'Belum termasuk ongkos kirim.'),
                SumberAcuan(k.item.map((i) => i.produk)),
              ],
      ),
    );
  }
}

class _Barang extends ConsumerWidget {
  const _Barang(this.item, this.jumlah);

  final ItemKeranjang item;
  final double jumlah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final p = item.produk;
    final sepakat = item.hargaSepakat;
    final harga = sepakat ?? p.harga;
    void ubah(double j) => ubahKeranjang(context, ref, p, j);
    void hapusSepakat() => bukaLembar<void>(
      context,
      judul: 'Hapus harga sepakat?',
      isi: (lembar) => [
        Text('Kesepakatan ${angka(jumlah)} ${p.satuan} dengan ${p.penjual.nama} ikut batal. Setelah itu harga normal yang berlaku.', style: Teks.sub),
        const SizedBox(height: 18),
        Tombol(
          'Hapus dari keranjang',
          gaya: GayaTombol.bahaya,
          onTap: () {
            Navigator.pop(lembar);
            ubah(0);
          },
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(15), child: FotoProduk(p, ukuran: 52)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nama, style: Teks.hl),
                Text(
                  '${sepakat == null ? '' : 'Harga sepakat '}${rupiah(harga)}/${p.satuan}',
                  style: Teks.sub.copyWith(color: sepakat == null ? w.tinta2 : w.hijau),
                ),
                if (p.acuan != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 5, bottom: 3),
                    child: GarisAcuan(harga: harga, acuan: p.acuan!.harga),
                  ),
                if (item.masalah != null) Text(item.masalah!, style: Teks.foot.copyWith(color: w.merah)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (sepakat != null)
                      Expanded(
                        child: Wrap(
                          spacing: 14,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text('${angka(jumlah)} ${p.satuan}', style: Teks.sub),
                            Tautan('Hapus', onTap: hapusSepakat),
                          ],
                        ),
                      )
                    else if (p.tersedia)
                      PengaturJumlah(
                        nama: p.nama,
                        teks: '${angka(jumlah)} ${p.satuan}',
                        // Kalau stok turun, sekali tekan langsung ke jumlah yang masih ada.
                        onKurang: () => ubah(jumlah > p.stok ? p.stok : (jumlah > 1 ? jumlah - 1 : 0)),
                        onTambah: jumlah + 1 > p.stok ? null : () => ubah(jumlah + 1),
                      )
                    else
                      Tautan('Hapus', onTap: () => ubah(0)),
                    Flexible(
                      child: Text(rupiah(item.subtotal), style: Teks.hl.copyWith(color: item.masalah == null && jumlah == item.jumlah ? null : w.tinta2)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

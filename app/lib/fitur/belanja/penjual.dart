import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/format.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/tombol.dart';
import '../chat/chat.dart';
import '../moderasi/laporkan.dart';
import 'data.dart';
import 'produk_ui.dart';

/// Layar 16.
class LayarPenjual extends ConsumerWidget {
  const LayarPenjual({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(penjualProvider(id));
    final p = data.value;
    return Halaman(
      judul: p?.data.nama ?? 'Penjual',
      keterangan: p == null ? null : '${p.data.peran}, ${p.data.lokasi}.',
      tab: '/katalog',
      bilah: BilahKeranjang.untuk(ref),
      aksi: const TombolKeranjang(),
      onSegarkan: () => ref.refresh(penjualProvider(id).future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(penjualProvider(id)),
        isi: (p) => [
          Fakta([
            p.rating == null ? ('Baru', 'Belum ada ulasan') : ('${angka(p.rating!)} dari 5', '${ribuan(p.jumlahUlasan)} ulasan'),
            (ribuan(p.jumlahTerjual), 'Pesanan selesai'),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Tombol('Chat penjual', ikon: 'chat', gaya: GayaTombol.kedua, onTap: () => bukaChat(context, ref, {'penjual_id': id})),
          ),
          if (p.produk.isEmpty)
            const Keadaan(ikon: 'box', judul: 'Belum ada barang', keterangan: 'Penjual ini belum mengisi stok hari ini.')
          else ...[
            const JudulBagian('Dijual hari ini'),
            KisiProduk(p.produk),
            SumberAcuan(p.produk),
          ],
          if (p.ulasan.isNotEmpty) ...[
            const JudulBagian('Ulasan pembeli'),
            Grup(
              anak: [
                for (final u in p.ulasan)
                  Baris(
                    ikon: 'star',
                    judul: '${u.bintang} dari 5, ${u.nama}',
                    keterangan: [u.produk, ?u.label, ?u.isi].join('. '),
                    panah: false,
                    onTap: () => laporkanKonten(context, ref, 'ulasan', u.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

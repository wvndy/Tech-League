import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../belanja/produk_ui.dart';
import '../notifikasi/kepala.dart';
import 'model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../komponen/tombol.dart';
import 'data.dart';

/// Pilihan di atas layar 38 dan 40.
class SegmenPesanan extends StatelessWidget {
  const SegmenPesanan(this.rute, {super.key});

  final String rute;

  @override
  Widget build(BuildContext context) =>
      Segmen(pilihan: const {'/toko/pesanan': 'Pesanan', '/toko/penawaran': 'Penawaran'}, terpilih: rute, onPilih: (v) => context.go(v));
}

/// Bilah pemakaian stok. Tiap bagian berisi lebar 0 sampai 1 dan apakah masih tawar balik.
class BilahStok extends StatelessWidget {
  const BilahStok(this.bagian, {super.key});

  final List<(double, bool)> bagian;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 12,
            color: w.isian2,
            child: LayoutBuilder(
              builder: (_, ruang) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (lebar, balik) in bagian)
                    SizedBox(
                      width: ruang.maxWidth * lebar,
                      child: ColoredBox(color: balik ? w.kuning : w.utama),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BarisKiriman extends StatelessWidget {
  const BarisKiriman(this.kiriman, {super.key, this.ringkas = false});

  final Kiriman kiriman;

  /// Di beranda toko: satu keterangan dengan panah, tanpa harga.
  final bool ringkas;

  @override
  Widget build(BuildContext context) {
    final k = kiriman;
    final barang = [for (final i in k.item) '${i.nama}, ${angka(i.jumlah)} ${i.satuan}'];
    final jadwal = switch (k.status) {
      'dikirim' => 'Sedang diantar',
      'tiba' => 'Sampai ${k.tibaPada}',
      _ => k.kirim,
    };
    return Baris(
      depan: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: FotoProduk.dari(foto: k.item.first.foto, kategori: k.item.first.kategori, ukuran: 52),
      ),
      judul: k.pembeli,
      keterangan: ringkas ? '${barang.join('; ')}. $jadwal' : '${barang.join('\n')}\n$jadwal',
      kanan: ringkas ? null : Text(rupiah(k.total), style: Teks.hl),
      panah: ringkas,
      onTap: () => context.push('/toko/pengiriman/${k.id}'),
    );
  }
}

/// Kanan atas layar penjual: penawaran yang menunggu jawaban.
class TombolPenawaran extends ConsumerWidget {
  const TombolPenawaran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banyak = ref.watch(tokoProvider).value?.penawaran?.banyak ?? 0;
    return Kepala(TombolPil('tag', label: banyak == 0 ? 'Penawaran' : 'Penawaran, $banyak menunggu', angka: banyak, onTap: () => context.go('/toko/penawaran')));
  }
}

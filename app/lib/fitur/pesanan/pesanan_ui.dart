import 'package:flutter/material.dart';

import '../../inti/format.dart';
import '../../komponen/daftar.dart';
import 'model.dart';

/// Rincian barang dan biaya, dipakai di checkout dan pelacakan.
class RincianBiaya extends StatelessWidget {
  const RincianBiaya({super.key, required this.item, required this.ongkir, required this.biayaLayanan, required this.total, this.labelTotal = 'Total'});

  final List<ItemPesanan> item;
  final int ongkir, biayaLayanan, total;
  final String labelTotal;

  @override
  Widget build(BuildContext context) => Grup(
    anak: [
      for (final i in item) Rincian('${i.nama}, ${angka(i.jumlah)} ${i.satuan}', rupiah(i.subtotal)),
      Rincian('Ongkos kirim', rupiah(ongkir)),
      Rincian('Biaya layanan', rupiah(biayaLayanan)),
      Rincian(labelTotal, rupiah(total), tebal: true),
    ],
  );
}

/// Label status kecil di kanan kartu pesanan.
class LabelStatus extends StatelessWidget {
  const LabelStatus(this.pesanan, {super.key});

  final Pesanan pesanan;

  @override
  Widget build(BuildContext context) => Label(
    pesanan.ditinjau ? 'Ditinjau' : pesanan.label,
    gaya: switch (pesanan.status) {
      _ when pesanan.ditinjau => GayaLabel.kuning,
      StatusPesanan.menungguPembayaran => GayaLabel.kuning,
      StatusPesanan.selesai || StatusPesanan.dibatalkan || StatusPesanan.dikembalikan => GayaLabel.redup,
      _ => GayaLabel.utama,
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';

/// Layar 18. Tidak ada pesanan yang dibuat sebelum "Setujui draf" ditekan.
class LayarDraf extends ConsumerWidget {
  const LayarDraf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:run, :mengirim, :galat) = ref.watch(agenProvider);
    final draf = run?.draf;
    if (draf == null || run!.status != StatusRun.menungguPersetujuan) {
      return Halaman(
        judul: 'Periksa draf pesanan',
        isi: [
          Keadaan(
            ikon: 'spark',
            judul: 'Tidak ada draf yang menunggu',
            keterangan: 'Tulis kebutuhanmu, lalu agen menyusun drafnya.',
            tombol: 'Buka JALA AI',
            onTap: () => context.go('/ai'),
          ),
        ],
      );
    }
    final agen = ref.read(agenProvider.notifier);
    final penjual = draf.perPenjual;

    Future<void> putuskan(Future<bool> Function(Draf) tindakan) async {
      if (await tindakan(draf) && context.mounted) context.go('/ai');
    }

    return Halaman(
      judul: 'Periksa draf pesanan',
      keterangan: 'Kirim ${draf.waktu}.',
      dok: [
        if (galat != null) KotakGalat(galat),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Tombol('Ubah', gaya: GayaTombol.kedua, kaca: true, onTap: mengirim ? null : () => context.push('/ai/sesuaikan')),
            ),
            Expanded(
              child: Tombol('Setujui draf', kaca: true, memuat: mengirim, onTap: () => putuskan(agen.setujui)),
            ),
          ],
        ),
      ],
      isi: [
        for (final MapEntry(key: p, value: item) in penjual.entries) ...[
          const SizedBox(height: 22),
          Semantics(header: true, child: Text(p.nama, style: Teks.t3)),
          Grup(anak: [for (final i in item) _Barang(i)]),
        ],
        const SizedBox(height: 22),
        Semantics(header: true, child: const Text('Pengiriman', style: Teks.t3)),
        Grup(
          anak: [
            Baris(
              ikon: 'truck',
              judul: draf.pendingin ? 'Kurir pendingin JALA' : 'Kurir reguler',
              keterangan: penjual.length > 1 ? 'Diantar terpisah per penjual' : 'Satu kali antar',
              kanan: Text(rupiah(draf.ongkir), style: Teks.isi),
            ),
          ],
        ),
        Grup(
          anak: [
            Rincian('Subtotal', rupiah(draf.subtotal)),
            Rincian('Ongkos kirim', rupiah(draf.ongkir)),
            Rincian('Biaya layanan', rupiah(draf.biayaLayanan)),
            if (draf.hemat > 0) Rincian('Hemat dari acuan', rupiah(draf.hemat), warna: context.w.hijau),
            Rincian('Total', rupiah(draf.total), tebal: true),
          ],
        ),
        SumberAcuan(draf.item.map((i) => i.produk)),
        _Gerbang(penjual.length),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Tautan('Tolak draf ini', onTap: mengirim ? null : () => putuskan(agen.tolak)),
          ),
        ),
      ],
    );
  }
}

class _Barang extends StatelessWidget {
  const _Barang(this.item);

  final ItemDraf item;

  @override
  Widget build(BuildContext context) {
    final p = item.produk;
    final redup = context.w.tinta2;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(15), child: FotoProduk(p, ukuran: 52)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.nama, style: Teks.hl),
                  Text('Layak sampai ${p.layakSampai}', style: Teks.sub.copyWith(color: redup)),
                  if (p.acuan != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: GarisAcuan(harga: item.harga, acuan: p.acuan!.harga),
                    )
                  else
                    Text('Belum ada harga acuan', style: Teks.foot.copyWith(color: redup)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(rupiah(item.subtotal), style: Teks.hl),
                Text('${angka(item.jumlah)} ${p.satuan}', style: Teks.foot.copyWith(color: redup)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Batas yang jelas antara tindakan pengguna dan agen.
class _Gerbang extends StatelessWidget {
  const _Gerbang(this.penjual);

  final int penjual;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    Widget baris(String ikon, String teks, Color warna) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Ikon(ikon, ukuran: 18, tebal: 2.2, warna: warna),
          Expanded(child: Text(teks, style: Teks.sub)),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: w.permukaan, borderRadius: BorderRadius.circular(26)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text('Setelah kamu setuju', style: Teks.hl),
          ),
          baris('check', 'Pesanan ke $penjual penjual dibuat, menunggu pembayaran', w.utamaTinta),
          baris('check', 'Stoknya disimpan untukmu selama 30 menit', w.utamaTinta),
          const SizedBox(height: 10),
          ColoredBox(
            color: w.isian,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Agen tidak akan',
                      style: Teks.foot.copyWith(color: w.tinta2, fontWeight: FontWeight.w600),
                    ),
                  ),
                  baris('close', 'Membayar atau memotong saldo', w.tinta2),
                  baris('close', 'Membuat pesanan tanpa persetujuanmu', w.tinta2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

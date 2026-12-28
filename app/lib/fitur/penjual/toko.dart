import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';
import 'penjual_ui.dart';

/// Layar 33.
class LayarToko extends ConsumerWidget {
  const LayarToko({super.key});

  static String _sapa(int jam) => switch (jam) {
    < 4 => 'Malam',
    < 11 => 'Pagi',
    < 15 => 'Siang',
    < 18 => 'Sore',
    _ => 'Malam',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(tokoProvider);
    final sapa = _sapa(DateTime.now().hour);
    return Halaman(
      judul: data.hasValue ? '$sapa, ${data.requireValue.nama}' : sapa,
      akar: true,
      tab: '/toko',
      aksi: const TombolPenawaran(),
      onSegarkan: () => ref.refresh(tokoProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(tokoProvider),
        isi: (t) => [
          if (t.pesan.isNotEmpty)
            Grup(
              anak: [for (final (judul, isi) in t.pesan) Baris(ikon: 'bell', judul: judul, keterangan: 'Dari admin. $isi')],
            ),
          if (t.penawaran case final p?) _KartuTawaran(p) else const Petunjuk('check', 'Semua penawaran sudah dijawab.'),
          JudulBagian('Perlu diantar', tautan: 'Semua', onTap: () => context.go('/toko/pesanan')),
          if (t.kirim.isEmpty)
            Text('Tidak ada yang perlu diantar.', style: Teks.sub.copyWith(color: context.w.tinta2))
          else
            Grup(anak: [for (final k in t.kirim) BarisKiriman(k, ringkas: true)]),
          JudulBagian('Stok', tautan: 'Kelola', onTap: () => context.go('/toko/produk')),
          if (t.produk.isEmpty)
            Text('Belum ada produk di tokomu.', style: Teks.sub.copyWith(color: context.w.tinta2))
          else
            Grup(
              anak: [
                for (final p in t.produk)
                  Baris(
                    depan: ClipRRect(borderRadius: BorderRadius.circular(15), child: FotoProduk(p, ukuran: 52)),
                    judul: p.nama,
                    keterangan: p.labelLayak,
                    kanan: p.stok > 0 ? Text('${angka(p.stok)} ${p.satuan}', style: Teks.hl) : const Label('Habis', gaya: GayaLabel.kuning),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Tombol('Buat listing', ikon: 'plus', gaya: GayaTombol.kedua, onTap: () => context.go('/toko/listing')),
          const JudulBagian('Uangmu'),
          Text(rupiah(t.cair), style: Teks.besar),
          Text(
            'Simulasi, dari pesanan yang sudah diterima pembeli. ${rupiah(t.ditahan)} lagi masih ditahan.',
            style: Teks.sub.copyWith(color: context.w.tinta2),
          ),
        ],
      ),
    );
  }
}

class _KartuTawaran extends StatelessWidget {
  const _KartuTawaran(this.tawaran);

  final RingkasTawaran tawaran;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = tawaran;
    final cukup = t.diminta <= t.stokBebas;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Tekan(
        onTap: () => context.push('/toko/penawaran'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: w.permukaan,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: w.utama, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${t.banyak} penawaran ${t.nama.toLowerCase()}', style: Teks.t3),
              Text('Permintaan ${angka(t.diminta)} ${t.satuan}, stokmu ${angka(t.stokBebas)} ${t.satuan}', style: Teks.sub.copyWith(color: w.tinta2)),
              BilahStok([((t.stokBebas / t.diminta).clamp(0, 1).toDouble(), false)]),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Text(cukup ? 'Stok cukup untuk semua' : 'Tidak semua bisa dipenuhi', style: Teks.foot.copyWith(color: w.tinta2)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    decoration: BoxDecoration(color: w.utama, borderRadius: BorderRadius.circular(22)),
                    child: Text(
                      'Putuskan',
                      style: Teks.sub.copyWith(color: w.diUtama, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

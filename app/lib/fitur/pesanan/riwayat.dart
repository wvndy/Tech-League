import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import '../tawar/tawar.dart';
import 'data.dart';
import 'model.dart';
import 'pesanan_ui.dart';

/// Layar 27.
class LayarRiwayat extends ConsumerStatefulWidget {
  const LayarRiwayat({super.key});

  @override
  ConsumerState<LayarRiwayat> createState() => _LayarRiwayatState();
}

class _LayarRiwayatState extends ConsumerState<LayarRiwayat> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final sumber = daftarPesananProvider(_status);
    final penawaran = _status != 'selesai';
    return Halaman(
      judul: 'Pesanan',
      akar: true,
      tab: '/pesanan',
      aksi: const TombolKeranjang(),
      onSegarkan: () {
        ref.invalidate(tawaranSayaProvider);
        return ref.refresh(sumber.future).then((_) {}, onError: (_) {});
      },
      isi: [
        Segmen<String?>(
          pilihan: const {null: 'Semua', 'berjalan': 'Berjalan', 'selesai': 'Selesai'},
          terpilih: _status,
          onPilih: (v) => setState(() => _status = v),
        ),
        ...tampilkan(
          ref.watch(sumber),
          onCobaLagi: () => ref.invalidate(sumber),
          tinggi: const [140, 140, 140],
          isi: (daftar) => daftar.isEmpty
              ? [
                  Keadaan(
                    ikon: 'clock',
                    judul: 'Tidak ada pesanan',
                    keterangan: 'Pesanan yang kamu buat muncul di sini.',
                    tombol: 'Lihat katalog',
                    onTap: () => context.go('/katalog'),
                  ),
                ]
              : [for (final p in daftar) _KartuPesanan(p, key: ValueKey(p.id))],
        ),
        if (penawaran) const PenawaranSaya(),
      ],
    );
  }
}

class _KartuPesanan extends ConsumerWidget {
  const _KartuPesanan(this.pesanan, {super.key});

  final Pesanan pesanan;

  Future<void> _beliLagi(BuildContext context, WidgetRef ref) async {
    try {
      final semua = await ref.read(aksiPesananProvider).beliLagi(pesanan);
      if (!context.mounted) return;
      if (!semua) tampilkanPesan(context, 'Sebagian barang sedang tidak tersedia');
      context.push('/keranjang');
    } on GalatApi catch (e) {
      if (context.mounted) tampilkanPesan(context, e.pesan);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final p = pesanan;
    final rincian = '/pesanan/${p.id}';
    return Grup(
      anak: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Tekan(
                onTap: () => context.push(rincian),
                child: Row(
                  spacing: 12,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: FotoProduk.dari(foto: p.item.first.foto, kategori: p.item.first.kategori, ukuran: 52),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.namaBarang, style: Teks.hl),
                          Text('${p.dibuat}, ${rupiah(p.total)}', style: Teks.sub.copyWith(color: w.tinta2)),
                          if (p.status == StatusPesanan.dikembalikan) Text('Dana kembali ${rupiah(p.total)}', style: Teks.sub.copyWith(color: w.tinta2)),
                        ],
                      ),
                    ),
                    LabelStatus(p),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: switch (p.status) {
                  _ when p.ditinjau => TombolAksi('Lihat laporan', onTap: () => context.push(rincian)),
                  StatusPesanan.menungguPembayaran => TombolAksi('Bayar', utama: true, onTap: () => context.push('$rincian/bayar')),
                  StatusPesanan.tiba => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TombolAksi('Konfirmasi', utama: true, onTap: () => context.push('$rincian/terima')),
                      TombolAksi('Laporkan', onTap: () => context.push('$rincian/lapor')),
                    ],
                  ),
                  StatusPesanan.selesai || StatusPesanan.dibatalkan || StatusPesanan.dikembalikan => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TombolAksi('Beli lagi', onTap: () => _beliLagi(context, ref)),
                      if (p.bisaDiulas) TombolAksi('Beri ulasan', onTap: () => context.push('$rincian/ulasan')),
                    ],
                  ),
                  _ => TombolAksi('Lacak', onTap: () => context.push(rincian)),
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

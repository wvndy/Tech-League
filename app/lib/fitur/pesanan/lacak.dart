import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';
import 'pesanan_ui.dart';

/// Layar 22.
class LayarLacak extends ConsumerStatefulWidget {
  const LayarLacak({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarLacak> createState() => _LayarLacakState();
}

class _LayarLacakState extends ConsumerState<LayarLacak> {
  bool _maju = false;

  Future<void> _majukan(Pesanan p) async {
    setState(() => _maju = true);
    try {
      final baru = await ref.read(aksiPesananProvider).majukanKurir(p);
      if (mounted) tampilkanPesan(context, 'Simulasi: ${baru.label.toLowerCase()}');
    } on GalatApi catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _maju = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(pesananProvider(widget.id));
    final p = data.value;
    final (hari, jam) = p == null ? ('', '') : pisahWaktu(p.tiba);

    return Halaman(
      judul: switch (p?.status) {
        null => 'Lacak pesanan',
        StatusPesanan.menungguPembayaran => 'Menunggu pembayaran',
        StatusPesanan.tiba => 'Barang sudah tiba',
        StatusPesanan.selesai => 'Pesanan selesai',
        StatusPesanan.dibatalkan => 'Pesanan dibatalkan',
        _ => 'Tiba $hari',
      },
      keterangan: switch (p?.status) {
        null => null,
        StatusPesanan.menungguPembayaran => '${p!.kode}, bayar sebelum ${p.bayarSebelum}',
        StatusPesanan.dibayar || StatusPesanan.diproses || StatusPesanan.dikirim => '$jam. ${p!.kode}',
        _ => p!.kode,
      },
      onSegarkan: () => ref.refresh(pesananProvider(widget.id).future).then((_) {}, onError: (_) {}),
      dok: [
        if (p?.status == StatusPesanan.menungguPembayaran) Tombol('Bayar sekarang', kaca: true, onTap: () => context.push('/pesanan/${p!.id}/bayar')),
        if (p?.diantar ?? false) const Tombol('Konfirmasi setelah barang tiba', kaca: true, onTap: null),
        if (p?.status == StatusPesanan.tiba) Tombol('Periksa dan konfirmasi', kaca: true, onTap: () => context.push('/pesanan/${p!.id}/terima')),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(pesananProvider(widget.id)),
        tinggi: const [290, 174],
        isi: (p) => [
          if (p.status == StatusPesanan.dibatalkan)
            const Keadaan(ikon: 'clock', judul: 'Tidak dibayar tepat waktu', keterangan: 'Tidak ada uang yang ditarik, dan stoknya kembali ke penjual.')
          else if (p.status != StatusPesanan.menungguPembayaran)
            _Tahap(p),
          if (p.diantar)
            Grup(
              anak: [
                Baris(
                  ikon: 'truck',
                  judul: _maju ? 'Memajukan kurir' : 'Majukan kurir simulasi',
                  keterangan: 'Tidak ada kurir sungguhan. Ketuk untuk ke tahap berikutnya.',
                  onTap: _maju ? null : () => _majukan(p),
                ),
              ],
            ),
          RincianBiaya(
            item: p.item,
            ongkir: p.ongkir,
            biayaLayanan: p.biayaLayanan,
            total: p.total,
            labelTotal: p.dibayarPada == null ? 'Total' : 'Total dibayar',
          ),
          Grup(
            anak: [
              if (p.alamat != null) Baris(ikon: 'pin', judul: 'Dikirim ke', keterangan: p.alamat),
              Baris(ikon: 'truck', judul: p.kurir, keterangan: '$hari, ${jam.toLowerCase()}'),
              for (final k in p.pengiriman)
                Baris(ikon: 'box', judul: k.penjual, keterangan: k.resi == null ? 'Resi dibuat saat barang dikirim' : 'Resi ${k.resi}'),
              if (p.metode != null) Baris(ikon: 'wallet', judul: p.metode!, keterangan: 'Pembayaran simulasi, ${p.dibayarPada}'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lima tahap pesanan. Titik kuning adalah tahap yang sedang berjalan.
class _Tahap extends StatelessWidget {
  const _Tahap(this.pesanan);

  final Pesanan pesanan;

  @override
  Widget build(BuildContext context) {
    final p = pesanan;
    final kini = p.status.index - StatusPesanan.dibayar.index;
    final selesai = p.status == StatusPesanan.selesai;
    final kiriman = p.pengiriman.firstOrNull;
    final tahap = [
      ('Dibayar', 'Dana simulasi ditahan di escrow'),
      ('Dikemas penjual', kini >= 1 ? 'Penjual menyiapkan barang' : 'Menunggu penjual'),
      ('Di jalan', kiriman?.dikirim == null ? 'Menunggu kurir' : 'Berangkat ${kiriman!.dikirim}'),
      ('Tiba di alamatmu', kini == 3 ? 'Periksa barang sebelum konfirmasi' : (kiriman?.tiba ?? 'Menunggu kurir')),
      ('Diterima', selesai ? 'Dana simulasi cair ke penjual, ${p.selesaiPada}' : 'Dana cair ke penjual setelah kamu konfirmasi'),
    ];
    return Grup(
      anak: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final (i, (judul, isi)) in tahap.indexed)
                _Titik(judul, isi, lewat: i < kini || selesai, kini: i == kini && !selesai, terakhir: i == tahap.length - 1),
            ],
          ),
        ),
      ],
    );
  }
}

class _Titik extends StatelessWidget {
  const _Titik(this.judul, this.isi, {required this.lewat, required this.kini, required this.terakhir});

  final String judul, isi;
  final bool lewat, kini, terakhir;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final redup = !lewat && !kini;
    return Semantics(
      container: true,
      label: lewat ? 'Selesai' : (kini ? 'Sedang berjalan' : 'Belum'),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            SizedBox(
              width: 22,
              child: Column(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: kini ? w.kuningLembut : null),
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: lewat ? w.utama : (kini ? w.kuning : w.isian2)),
                    ),
                  ),
                  if (!terakhir) Expanded(child: Container(width: 2, color: lewat ? w.utama : w.isian2)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: terakhir ? 0 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: Teks.sub.copyWith(fontWeight: redup ? null : FontWeight.w600, color: redup ? w.tinta2 : null),
                    ),
                    Text(isi, style: Teks.sub.copyWith(color: w.tinta2)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

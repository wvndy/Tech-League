import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/tahap.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import '../chat/chat.dart';
import 'data.dart';
import 'model.dart';
import 'pesanan_ui.dart';

/// Layar 22.
class LayarLacak extends ConsumerWidget {
  const LayarLacak({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(pesananProvider(id));
    final p = data.value;
    final (hari, jam) = p == null ? ('', '') : pisahWaktu(p.tiba);

    return Halaman(
      aksi: const TombolKeranjang(),
      judul: switch (p?.status) {
        null => 'Lacak pesanan',
        StatusPesanan.menungguPembayaran => 'Menunggu pembayaran',
        StatusPesanan.tiba => p!.dilaporkan ? 'Laporan ditinjau' : 'Barang sudah tiba',
        StatusPesanan.selesai => 'Pesanan selesai',
        StatusPesanan.dibatalkan => 'Pesanan dibatalkan',
        StatusPesanan.dikembalikan => 'Dana dikembalikan',
        _ => 'Tiba $hari',
      },
      keterangan: switch (p?.status) {
        null => null,
        StatusPesanan.menungguPembayaran => '${p!.kode}, bayar sebelum ${p.bayarSebelum}',
        StatusPesanan.dibayar || StatusPesanan.diproses || StatusPesanan.dikirim => '$jam. ${p!.kode}',
        _ => p!.kode,
      },
      onSegarkan: () => ref.refresh(pesananProvider(id).future).then((_) {}, onError: (_) {}),
      dok: [
        if (p?.status == StatusPesanan.menungguPembayaran) Tombol('Bayar sekarang', kaca: true, onTap: () => context.push('/pesanan/${p!.id}/bayar')),
        if (p?.diantar ?? false) const Tombol('Konfirmasi setelah barang tiba', kaca: true, onTap: null),
        if (p?.bisaDiulas ?? false) Tombol('Beri ulasan', kaca: true, onTap: () => context.push('/pesanan/${p!.id}/ulasan')),
        if (p?.bisaDiperiksa ?? false) Tombol('Periksa dan konfirmasi', kaca: true, onTap: () => context.push('/pesanan/${p!.id}/terima')),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(pesananProvider(id)),
        tinggi: const [290, 174],
        isi: (p) => [
          if (p.status == StatusPesanan.dibatalkan)
            const Keadaan(ikon: 'clock', judul: 'Tidak dibayar tepat waktu', keterangan: 'Tidak ada uang yang ditarik, dan stoknya kembali ke penjual.')
          else if (p.status == StatusPesanan.dikembalikan)
            Keadaan(
              ikon: 'wallet',
              judul: '${rupiah(p.total)} kembali',
              keterangan: 'Admin mengembalikan dana simulasi ke ${p.metode ?? 'metode pembayaranmu'}, ${p.selesaiPada}.',
            )
          else if (p.status != StatusPesanan.menungguPembayaran)
            _Tahap(p),
          if (p.ditinjau) const Petunjuk('shield', 'Laporanmu sedang ditinjau admin. Dana tetap ditahan sampai ada keputusan.'),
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
                Baris(
                  ikon: 'box',
                  judul: k.penjual,
                  keterangan: k.tiba != null
                      ? 'Sampai ${k.tiba}'
                      : k.dikirim != null
                      ? 'Berangkat ${k.dikirim}'
                      : 'Belum berangkat',
                  panah: false,
                  kanan: k.penjualId == null ? null : Text('Chat', style: Teks.sub.copyWith(color: context.w.utamaTinta, fontWeight: FontWeight.w600)),
                  onTap: k.penjualId == null ? null : () => bukaChat(context, ref, {'penjual_id': k.penjualId}),
                ),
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
    // Beberapa penjual bisa berangkat dan sampai pada jam yang berbeda.
    String antar(List<String> jam, String kata, String belum) => switch (jam.length) {
      0 => belum,
      final n when n < p.pengiriman.length => '$n dari ${p.pengiriman.length} penjual ${kata.toLowerCase()}',
      _ => '$kata ${jam.last}',
    };
    final berangkat = [for (final k in p.pengiriman) ?k.dikirim];
    final sampai = [for (final k in p.pengiriman) ?k.tiba];
    final tahap = [
      ('Dibayar', 'Dana simulasi ditahan di escrow'),
      ('Dikemas penjual', kini >= 1 ? 'Penjual menyiapkan barang' : 'Menunggu penjual'),
      ('Di jalan', antar(berangkat, 'Berangkat', 'Menunggu penjual berangkat')),
      (
        'Tiba di alamatmu',
        kini == 3 ? (p.dilaporkan ? 'Masalah sudah dilaporkan' : 'Periksa barang sebelum konfirmasi') : antar(sampai, 'Sampai', 'Menunggu penjual sampai'),
      ),
      ('Diterima', selesai ? 'Dana simulasi cair ke penjual, ${p.selesaiPada}' : 'Dana cair ke penjual'),
    ];
    return GarisTahap(tahap, kini: selesai ? tahap.length : kini);
  }
}

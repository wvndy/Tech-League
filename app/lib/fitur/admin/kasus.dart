import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import '../notifikasi/kepala.dart';
import 'data.dart';
import 'model.dart';

/// Layar 55.
class LayarKasus extends ConsumerWidget {
  const LayarKasus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(ringkasanAdminProvider);
    final r = data.value;
    return Halaman(
      judul: switch (r?.baru.length) {
        null => 'Kasus',
        0 => 'Semua ditinjau',
        final n => '$n kasus menunggu',
      },
      keterangan: switch (r?.pemeriksaan) {
        null => null,
        final p => 'Sistem memeriksa ${ribuan(p.produk)} produk dan ${ribuan(p.pesanan)} pesanan berjalan pukul ${p.jam}.',
      },
      akar: true,
      tab: '/admin',
      aksi: const TombolTindakan(),
      onSegarkan: () => ref.refresh(ringkasanAdminProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(ringkasanAdminProvider),
        isi: (r) => [
          if (r.tindakan > 0) _KartuTindakan(r.tindakan),
          if (r.baru.isEmpty)
            const Keadaan(ikon: 'check', judul: 'Tidak ada kasus', keterangan: 'Sistem memeriksa lagi setiap jam.')
          else
            Grup(anak: [for (final k in r.baru) _BarisKasus(k)]),
          SumberAcuan(r.baru.map((k) => k.produk).nonNulls),
          if (r.diarahkan.isNotEmpty) ...[
            const JudulBagian('Sudah diberi arahan'),
            Grup(
              anak: [for (final k in r.diarahkan) Baris(judul: k.judul, keterangan: k.arahan, onTap: () => context.push('/admin/kasus/${k.id}'))],
            ),
          ],
          const JudulBagian('Platform hari ini'),
          Fakta([
            ('${r.platform.diBawahAcuan}%', 'Produk di bawah acuan'),
            (rupiah(r.platform.danaDitahan), 'Dana simulasi ditahan'),
            ('${r.platform.bersengketa}%', 'Pesanan bersengketa'),
            (ribuan(r.platform.penjualAktif), 'Penjual aktif'),
          ]),
        ],
      ),
    );
  }
}

class _BarisKasus extends StatelessWidget {
  const _BarisKasus(this.kasus);

  final Kasus kasus;

  @override
  Widget build(BuildContext context) {
    final p = kasus.produk;
    return Baris(
      judul: kasus.judul,
      keterangan: kasus.ringkasan,
      bawah: p?.acuan == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: GarisAcuan(harga: p!.harga, acuan: p.acuan!.harga),
            ),
      kanan: Label(kasus.tinggi ? 'Tinggi' : 'Sedang', gaya: kasus.tinggi ? GayaLabel.merah : GayaLabel.kuning),
      panah: false,
      onTap: () => context.push('/admin/kasus/${kasus.id}'),
    );
  }
}

class _KartuTindakan extends StatelessWidget {
  const _KartuTindakan(this.banyak);

  final int banyak;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: w.permukaan,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: w.utama, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$banyak tindakan siap diperiksa', style: Teks.t3),
          Text('Belum ada yang dijalankan', style: Teks.sub.copyWith(color: w.tinta2)),
          const SizedBox(height: 12),
          Tombol('Periksa', onTap: () => context.push('/admin/tindakan')),
        ],
      ),
    );
  }
}

/// Kanan atas layar admin: tindakan agen yang menunggu diperiksa.
class TombolTindakan extends ConsumerWidget {
  const TombolTindakan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banyak = ref.watch(ringkasanAdminProvider).value?.tindakan ?? 0;
    return Kepala(TombolPil('spark', label: banyak == 0 ? 'Tindakan' : 'Tindakan, $banyak menunggu', angka: banyak, onTap: () => context.push('/admin/tindakan')));
  }
}

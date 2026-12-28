import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'penjual_ui.dart';

/// Layar 40.
class LayarPesananMasuk extends ConsumerStatefulWidget {
  const LayarPesananMasuk({super.key});

  @override
  ConsumerState<LayarPesananMasuk> createState() => _LayarPesananMasukState();
}

class _LayarPesananMasukState extends ConsumerState<LayarPesananMasuk> {
  String _status = 'perlu';

  @override
  Widget build(BuildContext context) {
    final sumber = daftarKirimanProvider(_status);
    return Halaman(
      judul: 'Pesanan',
      aksi: const TombolPenawaran(),
      akar: true,
      tab: '/toko/pesanan',
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      isi: [
        const SegmenPesanan('/toko/pesanan'),
        Keping(pilihan: const {'perlu': 'Perlu diantar', 'terkirim': 'Sudah sampai'}, terpilih: _status, onPilih: (v) => setState(() => _status = v)),
        ...tampilkan(
          ref.watch(sumber),
          onCobaLagi: () => ref.invalidate(sumber),
          tinggi: const [90, 90],
          isi: (daftar) => daftar.isEmpty
              ? [
                  Keadaan(
                    ikon: 'box',
                    judul: _status == 'perlu' ? 'Tidak ada yang perlu diantar' : 'Belum ada yang sampai',
                    keterangan: 'Pesanan baru muncul di sini setelah pembeli membayar.',
                  ),
                ]
              : [
                  Grup(anak: [for (final k in daftar) BarisKiriman(k)]),
                ],
        ),
      ],
    );
  }
}

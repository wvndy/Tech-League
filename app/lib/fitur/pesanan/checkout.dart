import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/data.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';
import 'pesanan_ui.dart';

/// Layar 20. Pesanan baru dibuat setelah "Pilih pembayaran" ditekan.
class LayarCheckout extends ConsumerStatefulWidget {
  const LayarCheckout({super.key});

  @override
  ConsumerState<LayarCheckout> createState() => _LayarCheckoutState();
}

class _LayarCheckoutState extends ConsumerState<LayarCheckout> {
  PilihanCheckout _pilih = (tanggal: null, slot: null, kurir: null);
  Checkout? _terakhir;
  bool _mengirim = false;
  String? _galat;

  Future<void> _waktu(Checkout c) async {
    final w = await bukaLembar<PilihanWaktu>(
      context,
      judul: 'Waktu antar',
      isi: (context) => [for (final w in c.pilihanWaktu) Pilihan(judul: w.label, terpilih: w.label == c.waktu, onTap: () => Navigator.pop(context, w))],
    );
    if (w != null && mounted) setState(() => _pilih = (tanggal: w.tanggal, slot: w.slot, kurir: _pilih.kurir));
  }

  Future<void> _kurir(Checkout c) async {
    final kode = await bukaLembar<String>(
      context,
      judul: 'Pilih pengiriman',
      isi: (context) => [
        for (final k in c.pilihanKurir)
          Pilihan(
            judul: '${k.nama}, ${rupiah(k.ongkir)}',
            keterangan: k.keterangan,
            terpilih: k.kode == c.kurir,
            onTap: k.bisa ? () => Navigator.pop(context, k.kode) : null,
          ),
      ],
    );
    if (kode != null && mounted) setState(() => _pilih = (tanggal: _pilih.tanggal, slot: _pilih.slot, kurir: kode));
  }

  Future<void> _buat(Checkout c) async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    try {
      final p = await ref.read(aksiPesananProvider).buat(c);
      if (mounted) context.go('/pesanan/${p.id}/bayar');
    } on GalatApi catch (e) {
      if (!mounted) return;
      ref.invalidate(checkoutProvider);
      setState(() {
        _mengirim = false;
        _galat = e.pesan;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(checkoutProvider(_pilih));
    if (data.hasValue && !data.hasError) _terakhir = data.requireValue;
    // Rincian lama tetap tampil selama pilihan baru dihitung server.
    final c = data.hasError ? null : _terakhir;
    final alamat = ref.watch(alamatProvider);
    final utama = alamat.value?.where((a) => a.utama).firstOrNull;
    final siap = c != null && !data.isLoading && utama != null;

    return Halaman(
      aksi: const TombolKeranjang(),
      judul: 'Checkout',
      dok: [
        if (_galat != null) KotakGalat(_galat!),
        Tombol('Pilih pembayaran', kaca: true, memuat: _mengirim, onTap: siap ? () => _buat(c) : null),
      ],
      isi: tampilkan(
        c != null ? AsyncData(c) : data,
        onCobaLagi: () {
          setState(() => _pilih = (tanggal: null, slot: null, kurir: null));
          ref.invalidate(checkoutProvider);
        },
        isi: (c) {
          final (hari, jam) = pisahWaktu(c.waktu);
          final kurir = c.pilihanKurir.firstWhere((k) => k.kode == c.kurir);
          return [
            Grup(
              anak: [
                Baris(
                  ikon: 'pin',
                  judul: utama?.nama ?? (alamat.isLoading ? 'Memuat alamat' : 'Tambah alamat'),
                  keterangan: utama?.alamat ?? 'Dibutuhkan sebelum membayar',
                  onTap: () => context.push('/alamat'),
                ),
                Baris(ikon: 'cal', judul: hari, keterangan: jam, onTap: _mengirim ? null : () => _waktu(c)),
                Baris(
                  ikon: 'truck',
                  judul: kurir.nama,
                  keterangan: kurir.keterangan,
                  kanan: Text(rupiah(c.ongkir), style: Teks.isi),
                  onTap: _mengirim ? null : () => _kurir(c),
                ),
              ],
            ),
            RincianBiaya(item: c.item, ongkir: c.ongkir, biayaLayanan: c.biayaLayanan, total: c.total),
            const Petunjuk('shield', 'Uangmu ditahan di escrow. Penjual menerimanya setelah kamu konfirmasi barang.'),
            const Petunjuk('alert', 'Simulasi: pembayaran, escrow, dan kurir di aplikasi ini tidak sungguhan.'),
          ];
        },
      ),
    );
  }
}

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
import 'data.dart';
import 'model.dart';

/// Layar 21. Pembayaran simulasi.
class LayarBayar extends ConsumerStatefulWidget {
  const LayarBayar({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarBayar> createState() => _LayarBayarState();
}

class _LayarBayarState extends ConsumerState<LayarBayar> {
  String? _metode;
  bool _mengirim = false;
  String? _galat;

  Future<void> _bayar(Pesanan p, String metode) async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    try {
      await ref.read(aksiPesananProvider).bayar(p, metode);
      if (!mounted) return;
      tampilkanPesan(context, 'Pembayaran simulasi berhasil');
      context.go('/pesanan/${p.id}');
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _mengirim = false;
        _galat = e.pesan;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(pesananProvider(widget.id));
    final p = data.value;
    final bisa = p?.status == StatusPesanan.menungguPembayaran;
    final metode = _metode ?? p?.pilihanBayar.firstOrNull?.kode;

    return Halaman(
      aksi: const TombolKeranjang(),
      judul: 'Pembayaran',
      keterangan: 'Simulasi. Tidak ada uang sungguhan yang berpindah.',
      dok: [if (bisa || _mengirim) Tombol('Bayar ${rupiah(p!.total)}', kaca: true, memuat: _mengirim, onTap: bisa ? () => _bayar(p, metode!) : null)],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(pesananProvider(widget.id)),
        isi: (p) => [
          if (!bisa && !_mengirim)
            Keadaan(
              ikon: p.status == StatusPesanan.dibatalkan ? 'clock' : 'check',
              judul: p.status == StatusPesanan.dibatalkan ? 'Pesanan sudah batal' : 'Pesanan sudah dibayar',
              keterangan: p.kode,
              tombol: 'Lihat pesanan',
              onTap: () => context.go('/pesanan/${p.id}'),
            )
          else ...[
            const SizedBox(height: 14),
            Text(rupiah(p.total), style: Teks.besar),
            if (p.bayarSebelum != null) Text('${p.kode}, bayar sebelum ${p.bayarSebelum}', style: Teks.sub.copyWith(color: context.w.tinta2)),
            if (_galat != null) KotakGalat(_galat!),
            Grup(
              anak: [
                for (final m in p.pilihanBayar)
                  Semantics(
                    selected: m.kode == metode,
                    child: Baris(
                      judul: m.nama,
                      keterangan: m.keterangan,
                      panah: false,
                      kanan: TandaPilih(m.kode == metode),
                      onTap: _mengirim
                          ? null
                          : () => setState(() {
                              _metode = m.kode;
                              _galat = null;
                            }),
                    ),
                  ),
              ],
            ),
            const Petunjuk('lock', 'JALA tidak meminta PIN atau data kartumu.'),
          ],
        ],
      ),
    );
  }
}

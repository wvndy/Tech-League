import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';

/// Layar 23. Pesanan baru selesai setelah pembeli mengonfirmasi dengan foto.
class LayarTerima extends ConsumerStatefulWidget {
  const LayarTerima({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarTerima> createState() => _LayarTerimaState();
}

class _LayarTerimaState extends ConsumerState<LayarTerima> {
  Uint8List? _foto;
  bool _dingin = false, _berat = false, _mengirim = false;
  String? _galat;

  Future<void> _ambilFoto() async {
    try {
      final foto = await ref.read(kameraProvider)();
      if (foto != null && mounted) setState(() => _foto = foto);
    } on PlatformException {
      if (mounted) tampilkanPesan(context, 'Kamera tidak bisa dibuka. Periksa izin kamera di pengaturan HP.');
    }
  }

  Future<void> _terima(Pesanan p) async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    try {
      await ref.read(aksiPesananProvider).terima(p, _foto!);
      if (!mounted) return;
      tampilkanPesan(context, 'Pesanan selesai');
      context.go('/pesanan/${p.id}');
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _mengirim = false;
        _galat = e.kolom('foto') ?? e.pesan;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(pesananProvider(widget.id));
    final p = data.value;
    final bisa = p?.status == StatusPesanan.tiba;
    final sesuai = _dingin && _berat;

    return Halaman(
      judul: 'Periksa barangmu',
      keterangan: 'Foto menjadi bukti penerimaan.',
      dok: [
        if (_galat != null) KotakGalat(_galat!),
        if (bisa || _mengirim)
          Tombol(
            _foto == null ? 'Ambil foto dulu' : (sesuai ? 'Konfirmasi barang diterima' : 'Periksa kondisi barang dulu'),
            kaca: true,
            memuat: _mengirim,
            onTap: bisa && _foto != null && sesuai ? () => _terima(p!) : null,
          ),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(pesananProvider(widget.id)),
        isi: (p) => [
          if (!bisa && !_mengirim)
            Keadaan(
              ikon: 'truck',
              judul: 'Belum perlu dikonfirmasi',
              keterangan: 'Konfirmasi hanya bisa dilakukan setelah barang tiba.',
              tombol: 'Lihat pesanan',
              onTap: () => context.go('/pesanan/${p.id}'),
            )
          else ...[
            _KotakFoto(_foto, onTap: _mengirim ? null : _ambilFoto),
            Grup(
              anak: [
                BarisSakelar(
                  ikon: 'leaf',
                  judul: 'Kondisi baik',
                  keterangan: 'Segar dan kemasannya utuh',
                  nyala: _dingin,
                  onUbah: (v) => setState(() => _dingin = v),
                ),
                BarisSakelar(
                  ikon: 'scale',
                  judul: 'Berat sesuai',
                  keterangan: 'Cocok dengan pesanan',
                  nyala: _berat,
                  onUbah: (v) => setState(() => _berat = v),
                ),
              ],
            ),
            Grup(
              anak: [
                Baris(ikon: 'wallet', judul: 'Setelah kamu konfirmasi', keterangan: 'Dana simulasi ${rupiah(p.total)} cair ke penjual dan pesanan ditutup.'),
                const Baris(
                  ikon: 'shield',
                  judul: 'Ada yang tidak sesuai?',
                  keterangan: 'Jangan konfirmasi. Dana tetap ditahan selama kamu belum menekan tombolnya.',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _KotakFoto extends StatelessWidget {
  const _KotakFoto(this.foto, {required this.onTap});

  final Uint8List? foto;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Tekan(
        label: foto == null ? null : 'Foto barang. Ketuk untuk foto ulang',
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: foto != null
              ? Image.memory(foto!, height: 210, width: double.infinity, fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true)
              : Container(
                  constraints: const BoxConstraints(minHeight: 170),
                  color: w.isian,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8,
                    children: [
                      const Ikon('cam'),
                      const Text('Foto barang yang diterima', style: Teks.hl, textAlign: TextAlign.center),
                      Text(
                        'Tekan untuk mengambil foto',
                        style: Teks.sub.copyWith(color: w.tinta2),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

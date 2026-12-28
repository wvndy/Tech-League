import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/kotak_foto.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';

/// Layar 25.
class LayarLapor extends ConsumerStatefulWidget {
  const LayarLapor({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarLapor> createState() => _LayarLaporState();
}

class _LayarLaporState extends ConsumerState<LayarLapor> {
  static const _minHuruf = 10;

  final _cerita = TextEditingController();
  String _alasan = 'Tidak segar';
  Uint8List? _foto;
  bool _mengirim = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _cerita.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cerita.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    try {
      final foto = await ref.read(kameraProvider)();
      if (foto != null && mounted) setState(() => _foto = foto);
    } on PlatformException {
      if (mounted) tampilkanPesan(context, 'Kamera tidak bisa dibuka. Periksa izin kamera di pengaturan HP.');
    }
  }

  Future<void> _kirim(Pesanan p) async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    try {
      await ref.read(aksiPesananProvider).lapor(p, _alasan, _cerita.text.trim(), _foto!);
      if (!mounted) return;
      tampilkanPesan(context, 'Laporan terkirim');
      context.go('/pesanan/${p.id}');
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() {
        _mengirim = false;
        _galat = e.kolom('foto') ?? e.kolom('keterangan') ?? e.pesan;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(pesananProvider(widget.id));
    final p = data.value;
    final bisa = p?.bisaDiperiksa ?? false;
    final cukup = _cerita.text.trim().length >= _minHuruf;

    return Halaman(
      aksi: const TombolKeranjang(),
      judul: 'Laporkan masalah',
      keterangan: 'Dana tetap ditahan sampai laporan selesai.',
      dok: [
        if (_galat != null) KotakGalat(_galat!),
        if (bisa || _mengirim)
          Tombol(
            !cukup
                ? 'Jelaskan masalahnya dulu'
                : _foto == null
                ? 'Ambil foto bukti dulu'
                : 'Kirim laporan',
            kaca: true,
            memuat: _mengirim,
            onTap: bisa && cukup && _foto != null ? () => _kirim(p!) : null,
          ),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(pesananProvider(widget.id)),
        isi: (p) => [
          if (!bisa && !_mengirim)
            Keadaan(
              ikon: 'shield',
              judul: p.dilaporkan ? 'Laporan sudah dikirim' : 'Belum bisa dilaporkan',
              keterangan: p.dilaporkan ? 'Lihat hasilnya di halaman pesanan.' : 'Masalah bisa dilaporkan setelah barang tiba dan sebelum kamu konfirmasi.',
              tombol: 'Lihat pesanan',
              onTap: () => context.go('/pesanan/${p.id}'),
            )
          else ...[
            const Padding(
              padding: EdgeInsets.only(top: 22),
              child: Text('Apa masalahnya?', style: Teks.t3),
            ),
            Keping(
              bungkus: true,
              pilihan: const {'Tidak segar': 'Tidak segar', 'Rusak': 'Rusak', 'Berat kurang': 'Berat kurang', 'Salah barang': 'Salah barang'},
              terpilih: _alasan,
              onPilih: (a) => setState(() => _alasan = a),
            ),
            Grup(
              anak: [Kolom(label: 'Jelaskan singkat', isi: _cerita, contoh: 'Contoh: 200 gram cabai layu saat tiba', banyakBaris: true, maks: 500)],
            ),
            KotakFoto(_foto, judul: 'Foto bukti', onTap: _mengirim ? null : _ambilFoto),
            const Petunjuk('clock', 'Admin meninjau laporan dan fotomu. Jika dikabulkan, dana simulasi kembali ke metode pembayaranmu.'),
          ],
        ],
      ),
    );
  }
}

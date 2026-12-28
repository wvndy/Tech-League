import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/gerbang.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';

/// Layar 57. Server menolak tindakan berisiko yang belum dikonfirmasi terpisah.
class LayarTindakan extends ConsumerStatefulWidget {
  const LayarTindakan({super.key, this.tab = false});

  /// Benar saat dibuka dari tab AI, jadi tanpa tombol kembali.
  final bool tab;

  @override
  ConsumerState<LayarTindakan> createState() => _LayarTindakanState();
}

class _LayarTindakanState extends ConsumerState<LayarTindakan> {
  final _lepas = <String>{}, _yakin = <String>{};
  bool _mengirim = false;
  int _selesai = 0;

  Future<void> _konfirmasi(List<Usulan> risiko) async {
    final yakin = await bukaLembar<bool>(
      context,
      judul: 'Konfirmasi tindakan berisiko',
      isi: (context) => [
        Text('Periksa sekali lagi. Dampaknya langsung terasa oleh penjual atau pembeli.', style: Teks.sub.copyWith(color: context.w.tinta2)),
        Grup(
          anak: [for (final u in risiko) Baris(ikon: 'alert', judul: u.judul, keterangan: u.keterangan)],
        ),
        const SizedBox(height: 14),
        Tombol('Izinkan', onTap: () => Navigator.pop(context, true)),
        const SizedBox(height: 8),
        Tombol('Jangan jalankan', gaya: GayaTombol.kedua, onTap: () => Navigator.pop(context, false)),
      ],
    );
    if (yakin == null || !mounted) return;
    final id = risiko.map((u) => u.id);
    setState(() => yakin ? _yakin.addAll(id) : _lepas.addAll(id));
  }

  Future<void> _jalankan(List<Usulan> pilih) async {
    setState(() => _mengirim = true);
    try {
      await ref.read(aksiAdminProvider).jalankan(pilih.map((u) => u.id), pilih.where((u) => u.berisiko && _yakin.contains(u.id)).map((u) => u.id));
      if (mounted) setState(() => _selesai = pilih.length);
    } on GalatApi catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  void _ubah(String id) => setState(() {
    if (!_lepas.remove(id)) {
      _lepas.add(id);
      // Mencentang lagi berarti harus dikonfirmasi lagi.
      _yakin.remove(id);
    }
  });

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(tindakanProvider);
    final semua = [for (final k in data.value ?? const <TindakanKasus>[]) ...k.usulan];
    final pilih = semua.where((u) => !_lepas.contains(u.id)).toList();
    final risiko = pilih.where((u) => u.berisiko && !_yakin.contains(u.id)).toList();

    if (_selesai > 0) {
      return Halaman(
        judul: 'Tindakan selesai',
        keterangan: '$_selesai tindakan dijalankan.',
        isi: [
          Keadaan(
            ikon: 'check',
            judul: 'Semua sudah dicatat',
            keterangan: 'Penjual melihat pesan admin di beranda tokonya.',
            tombol: 'Lihat audit log',
            onTap: () => context.push('/admin/audit'),
          ),
        ],
        dok: [Tombol('Kembali ke kasus', kaca: true, gaya: GayaTombol.kedua, onTap: () => context.go('/admin'))],
      );
    }

    return Halaman(
      judul: semua.isEmpty ? 'Tindakan' : 'Periksa ${semua.length} tindakan',
      akar: widget.tab,
      tab: widget.tab ? '/admin/ai' : null,
      keterangan: semua.isEmpty ? null : 'Hapus centang yang tidak perlu dijalankan.',
      onSegarkan: () => ref.refresh(tindakanProvider.future).then((_) {}, onError: (_) {}),
      dok: [
        if (semua.isNotEmpty)
          Tombol(
            pilih.isEmpty
                ? 'Pilih tindakan dulu'
                : risiko.isNotEmpty
                ? 'Konfirmasi ${risiko.length} tindakan berisiko'
                : 'Jalankan ${pilih.length} tindakan',
            kaca: true,
            memuat: _mengirim,
            onTap: pilih.isEmpty ? null : () => risiko.isNotEmpty ? _konfirmasi(risiko) : _jalankan(pilih),
          ),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(tindakanProvider),
        tinggi: const [150, 150, 180],
        isi: (daftar) => daftar.isEmpty
            ? [
                Keadaan(
                  ikon: 'check',
                  judul: 'Belum ada tindakan',
                  keterangan: 'Buka kasus lalu pilih Tindak lanjuti. Usulan agen muncul di sini.',
                  tombol: 'Buka kasus',
                  onTap: () => context.go('/admin'),
                ),
              ]
            : [
                for (final k in daftar) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: Semantics(header: true, child: Text(k.judul, style: Teks.t3)),
                  ),
                  Text(k.ringkasan, style: Teks.sub.copyWith(color: context.w.tinta2)),
                  Grup(
                    anak: [
                      for (final u in k.usulan)
                        MergeSemantics(
                          child: Semantics(
                            checked: !_lepas.contains(u.id),
                            child: Baris(
                              judul: u.judul,
                              keterangan: u.keterangan,
                              bawah: u.berisiko
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: _yakin.contains(u.id)
                                          ? const Label('Risiko sudah dikonfirmasi')
                                          : const Label('Berisiko, perlu konfirmasi', gaya: GayaLabel.kuning),
                                    )
                                  : null,
                              kanan: TandaPilih(!_lepas.contains(u.id)),
                              panah: false,
                              onTap: _mengirim ? null : () => _ubah(u.id),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                Gerbang(
                  setelahSetuju: ['${pilih.length} tindakan dijalankan berurutan', 'Penjual terkait menerima pesan di tokonya', 'Hasil dicatat di audit log'],
                  tidakAkan: const ['Memindahkan dana atau menonaktifkan produk tanpa konfirmasi terpisah'],
                ),
              ],
      ),
    );
  }
}

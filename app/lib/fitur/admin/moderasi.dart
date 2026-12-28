import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'kasus.dart';

typedef Aduan = ({int id, String alasan, int pelapor, String isi});

Map<String, List<Aduan>> _baca(Map<String, dynamic> j) => {
  for (final jenis in const ['produk', 'ulasan', 'chat'])
    jenis: [
      for (final a in j[jenis] as List) (id: (a as Map)['id'] as int, alasan: a['alasan'] as String, pelapor: a['pelapor'] as int, isi: a['isi'] as String),
    ],
};

final moderasiProvider = FutureProvider.autoDispose<Map<String, List<Aduan>>>((ref) async {
  ref.watch(sesiProvider);
  return _baca(await ref.read(apiProvider).ambil('/admin/moderasi'));
});

/// Layar 58.
class LayarModerasi extends ConsumerStatefulWidget {
  const LayarModerasi({super.key});

  @override
  ConsumerState<LayarModerasi> createState() => _LayarModerasiState();
}

class _LayarModerasiState extends ConsumerState<LayarModerasi> {
  String _jenis = 'produk';
  bool _mengirim = false;

  Future<void> _putus(Aduan a, String keputusan) async {
    setState(() => _mengirim = true);
    try {
      await ref.read(apiProvider).kirim('/admin/moderasi', {'jenis': _jenis, 'id': a.id, 'keputusan': keputusan});
      if (mounted) tampilkanPesan(context, keputusan == 'sembunyikan' ? 'Disembunyikan' : 'Dibiarkan tampil');
    } on GalatApi catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      ref.invalidate(moderasiProvider);
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(moderasiProvider);
    int banyak(String jenis) => data.value?[jenis]?.length ?? 0;
    return Halaman(
      judul: 'Moderasi',
      akar: true,
      tab: '/admin/moderasi',
      aksi: const TombolTindakan(),
      onSegarkan: () => ref.refresh(moderasiProvider.future).then((_) {}, onError: (_) {}),
      isi: [
        Segmen<String>(
          pilihan: {'produk': 'Listing ${banyak('produk')}', 'ulasan': 'Ulasan ${banyak('ulasan')}', 'chat': 'Chat ${banyak('chat')}'},
          terpilih: _jenis,
          onPilih: (v) => setState(() => _jenis = v),
        ),
        ...tampilkan(
          data,
          onCobaLagi: () => ref.invalidate(moderasiProvider),
          tinggi: const [130, 130],
          isi: (semua) => semua[_jenis]!.isEmpty
              ? const [Keadaan(ikon: 'check', judul: 'Antrean kosong', keterangan: 'Laporan pengguna muncul di sini.')]
              : [
                  for (final a in semua[_jenis]!)
                    Grup(
                      anak: [
                        Baris(ikon: 'alert', judul: a.alasan, keterangan: '${a.isi}\nDilaporkan ${a.pelapor} pengguna'),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                          child: Row(
                            spacing: 8,
                            children: [
                              Expanded(child: Tombol('Biarkan', gaya: GayaTombol.kedua, onTap: _mengirim ? null : () => _putus(a, 'biarkan'))),
                              Expanded(child: Tombol('Sembunyikan', gaya: GayaTombol.bahaya, onTap: _mengirim ? null : () => _putus(a, 'sembunyikan'))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  const Petunjuk('shield', 'Pemilik konten diberi tahu alasannya dan bisa menghubungi admin.'),
                ],
        ),
      ],
    );
  }
}

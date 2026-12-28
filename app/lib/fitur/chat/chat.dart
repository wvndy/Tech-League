import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/percakapan.dart';
import '../belanja/produk_ui.dart';
import '../moderasi/laporkan.dart';
import '../notifikasi/kepala_peran.dart';
import 'data.dart';

/// Membuka (atau membuat) obrolan lalu pindah ke layarnya.
/// [isi] salah satu dari {'penjual_id'}, {'pesanan_id'}, atau {'admin': true}.
Future<void> bukaChat(BuildContext context, WidgetRef ref, Map<String, dynamic> isi) async {
  try {
    final jawab = await ref.read(apiProvider).kirim('/obrolan', isi);
    if (context.mounted) context.push('/chat/${jawab['id']}');
  } on GalatApi catch (e) {
    if (context.mounted) tampilkanPesan(context, e.pesan);
  }
}

class LayarDaftarChat extends ConsumerWidget {
  const LayarDaftarChat({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(daftarObrolanProvider);
    return Halaman(
      judul: 'Chat',
      onSegarkan: () => ref.refresh(daftarObrolanProvider.future).then((_) {}, onError: (_) {}),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(daftarObrolanProvider),
        tinggi: const [180],
        isi: (daftar) => daftar.isEmpty
            ? const [Keadaan(ikon: 'chat', judul: 'Belum ada pesan', keterangan: 'Obrolanmu muncul di sini.')]
            : [
                Grup(
                  anak: [
                    for (final o in daftar)
                      Baris(
                        ikon: 'chat',
                        judul: o.nama,
                        keterangan: o.terakhir,
                        panah: false,
                        kanan: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 4,
                          children: [
                            Text(o.waktu, style: Teks.foot.copyWith(color: context.w.tinta2)),
                            if (o.baru > 0) Label('${o.baru} baru'),
                          ],
                        ),
                        onTap: () async {
                          await context.push('/chat/${o.id}');
                          ref.invalidate(daftarObrolanProvider);
                        },
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}

/// Layar 26. Dipakai pembeli, penjual, dan admin.
class LayarChat extends ConsumerStatefulWidget {
  const LayarChat({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarChat> createState() => _LayarChatState();
}

class _LayarChatState extends ConsumerState<LayarChat> {
  final _teks = TextEditingController();
  final _gulir = ScrollController();
  bool _mengirim = false;

  @override
  void dispose() {
    _teks.dispose();
    _gulir.dispose();
    super.dispose();
  }

  void _keBawah() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_gulir.hasClients) _gulir.animateTo(_gulir.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  });

  Future<void> _kirim(String isi) async {
    setState(() => _mengirim = true);
    try {
      await ref.read(apiProvider).kirim('/obrolan/${widget.id}/pesan', {'isi': isi.trim()});
      _teks.clear();
      ref.invalidate(percakapanProvider(widget.id));
    } on GalatApi catch (e) {
      // Tulisannya tetap ada supaya bisa dikirim ulang.
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sumber = percakapanProvider(widget.id);
    ref.listen(sumber, (lama, baru) {
      if (lama?.value?.pesan.length != baru.value?.pesan.length) _keBawah();
    });
    final data = ref.watch(sumber);
    final p = data.value;
    final peran = ref.watch(sesiProvider)?.peran;
    return Halaman(
      judul: p?.nama ?? 'Chat',
      aksi: const KepalaPeran(),
      keterangan: p?.keterangan,
      gulir: _gulir,
      melayang: KotakTulis(teks: _teks, petunjuk: 'Tulis pesan', onKirim: _mengirim || p == null ? null : _kirim),
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(sumber),
        tinggi: const [64, 64],
        isi: (p) => [
          for (final m in p.pesan)
            if (m.saya)
              GelembungSaya(m.isi)
            else
              // Ketuk pesan lawan bicara untuk melaporkannya.
              GestureDetector(
                onTap: m.disembunyikan || peran == Peran.admin ? null : () => laporkanKonten(context, ref, 'chat', m.id),
                child: GelembungLawan(m.isi),
              ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/tombol.dart';
import 'data.dart';
import 'model.dart';

/// Layar 17. Menjawab beberapa pertanyaan agen sekaligus, atau mengubah draf yang sudah ada.
class LayarSesuaikan extends ConsumerStatefulWidget {
  const LayarSesuaikan({super.key});

  @override
  ConsumerState<LayarSesuaikan> createState() => _LayarSesuaikanState();
}

class _LayarSesuaikanState extends ConsumerState<LayarSesuaikan> {
  final Map<int, String> _pilih = {};
  final _lain = TextEditingController();

  @override
  void dispose() {
    _lain.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (:run, :mengirim, :galat) = ref.watch(agenProvider);
    final agen = ref.read(agenProvider.notifier);
    final draf = run?.status == StatusRun.menungguPersetujuan ? run!.draf : null;
    final tanya = [if (draf != null) (teks: 'Kapan dikirim?', pilihan: draf.pilihanWaktu), if (run?.status == StatusRun.butuhJawaban) ...run!.pertanyaan];
    if (tanya.isEmpty) {
      return Halaman(
        judul: 'Sesuaikan pesanan',
        isi: [
          Keadaan(
            ikon: 'spark',
            judul: 'Tidak ada yang perlu disesuaikan',
            keterangan: 'Agen sedang tidak menunggu jawabanmu.',
            tombol: 'Buka JALA AI',
            onTap: () => context.go('/ai'),
          ),
        ],
      );
    }
    String? pilihan(int i) => _pilih[i] ?? draf?.waktu;

    return ListenableBuilder(
      listenable: _lain,
      builder: (context, _) {
        final lain = _lain.text.trim();
        final lengkap = draf != null
            ? lain.isNotEmpty || pilihan(0) != draf.waktu
            : lain.isNotEmpty || List.generate(tanya.length, (i) => tanya[i].pilihan.isEmpty || _pilih[i] != null).every((v) => v) && _pilih.isNotEmpty;

        Future<void> kirim() async {
          final isi = [
            if (draf != null)
              'Kirim ${pilihan(0)}.'
            else
              for (final (i, t) in tanya.indexed)
                if (_pilih[i] != null) '${t.teks} ${_pilih[i]}.',
            if (lain.isNotEmpty) lain,
          ].join(' ');
          final berhasil = draf != null ? await agen.mulai(isi, lanjutkan: run!.id) : await agen.jawab(isi);
          if (berhasil && context.mounted) context.go('/ai');
        }

        return Halaman(
          judul: 'Sesuaikan pesanan',
          keterangan: draf != null ? 'Agen menyusun ulang draf dari jawabanmu.' : 'Agen melanjutkan setelah kamu menjawab.',
          dok: [Tombol(draf != null ? 'Perbarui draf' : 'Kirim jawaban', kaca: true, memuat: mengirim, onTap: lengkap ? kirim : null)],
          isi: [
            for (final (i, t) in tanya.indexed) ...[
              const SizedBox(height: 22),
              Semantics(header: true, child: Text(t.teks, style: Teks.t3)),
              for (final p in t.pilihan) Pilihan(judul: p, terpilih: pilihan(i) == p, onTap: () => setState(() => _pilih[i] = p)),
            ],
            const SizedBox(height: 10),
            Grup(
              anak: [
                Kolom(
                  label: draf != null ? 'Perubahan lain' : 'Jawaban lain',
                  contoh: draf != null ? 'Contoh: cabai rawit jadi 5 kg' : 'Boleh dikosongkan',
                  isi: _lain,
                  onSelesai: FocusScope.of(context).unfocus,
                ),
              ],
            ),
            if (galat != null) KotakGalat(galat),
          ],
        );
      },
    );
  }
}

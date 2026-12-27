import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../inti/tema.dart';
import '../../../komponen/daftar.dart';
import '../../../komponen/halaman.dart';
import '../../../komponen/keadaan.dart';
import '../../../komponen/kolom.dart';
import '../../../komponen/tombol.dart';
import '../../agen/data.dart';
import '../../agen/langkah.dart';
import '../../agen/model.dart';

/// Layar 35. Pertanyaannya berasal dari agen, jadi jumlahnya bisa berbeda.
class LayarKlarifikasi extends ConsumerStatefulWidget {
  const LayarKlarifikasi({super.key});

  @override
  ConsumerState<LayarKlarifikasi> createState() => _LayarKlarifikasiState();
}

class _LayarKlarifikasiState extends ConsumerState<LayarKlarifikasi> {
  static const _banyak = ['', 'Satu', 'Dua', 'Tiga', 'Empat'];

  final _pilih = <int, String>{};
  final _tulis = <int, TextEditingController>{};
  final _lain = TextEditingController();

  @override
  void dispose() {
    _kosongkan();
    _lain.dispose();
    super.dispose();
  }

  void _kosongkan() {
    _pilih.clear();
    _lain.clear();
    for (final t in _tulis.values) {
      t.dispose();
    }
    _tulis.clear();
  }

  @override
  Widget build(BuildContext context) {
    final (:run, :mengirim, :galat) = ref.watch(listingProvider);
    ref.listen(listingProvider, (lama, baru) {
      if (lama?.run?.status == baru.run?.status || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      switch (baru.run?.status) {
        case StatusRun.menungguPersetujuan:
          context.go('/toko/listing/draf');
        // Alasan gagal dan tombol coba lagi ada di layar foto.
        case StatusRun.gagal:
          context.go('/toko/listing');
        // Pertanyaan baru, jadi jawaban lama tidak dipakai lagi.
        case StatusRun.butuhJawaban:
          setState(_kosongkan);
        default:
      }
    });

    final bekerja = run?.status == StatusRun.berjalan;
    final tanya = run?.status == StatusRun.butuhJawaban ? run!.pertanyaan : const <Pertanyaan>[];
    if (tanya.isEmpty) {
      return Halaman(
        judul: 'Lengkapi listing',
        dok: [if (bekerja) const Tombol('Agen menyusun draf', kaca: true, memuat: true, onTap: null)],
        isi: [
          if (bekerja)
            DaftarLangkah(run!.langkah, bekerja: true)
          else
            Keadaan(
              ikon: 'spark',
              judul: 'Tidak ada pertanyaan',
              keterangan: 'Agen sedang tidak menunggu jawabanmu.',
              tombol: 'Buka listing',
              onTap: () => context.go('/toko/listing'),
            ),
        ],
      );
    }

    final tulis = [for (final (i, t) in tanya.indexed) t.pilihan.isEmpty ? _tulis.putIfAbsent(i, TextEditingController.new) : null];
    return ListenableBuilder(
      listenable: Listenable.merge([...tulis, _lain]),
      builder: (context, _) {
        final jawaban = [for (final (i, t) in tulis.indexed) t?.text.trim() ?? _pilih[i] ?? ''];
        final lain = _lain.text.trim();
        final lengkap = lain.isNotEmpty || jawaban.every((j) => j.isNotEmpty);
        final kirim = [...jawaban, lain].where((j) => j.isNotEmpty).join('. ');
        return Halaman(
          judul: tanya.any((t) => t.pilihan.isNotEmpty) ? '${_banyak[tanya.length.clamp(1, 4)]} hal belum jelas' : 'Lengkapi listing',
          keterangan: run!.masukan.isEmpty ? null : 'Agen mencatat “${run.masukan}”',
          dok: [
            Tombol(
              lengkap ? 'Susun draf' : (tanya.length == 1 ? 'Jawab pertanyaannya' : 'Jawab ${_banyak[tanya.length.clamp(1, 4)].toLowerCase()} pertanyaan'),
              kaca: true,
              memuat: mengirim,
              onTap: lengkap ? () => ref.read(listingProvider.notifier).jawab(kirim) : null,
            ),
          ],
          isi: [
            for (final (i, t) in tanya.indexed) ...[
              const SizedBox(height: 22),
              Semantics(header: true, child: Text(t.teks, style: Teks.t3)),
              if (tulis[i] case final kolom?)
                Grup(
                  anak: [Kolom(label: 'Jawabanmu', isi: kolom, maks: 120, onSelesai: FocusScope.of(context).unfocus)],
                ),
              for (final p in t.pilihan) _opsi(i, p),
            ],
            if (tanya.any((t) => t.pilihan.isNotEmpty))
              Grup(
                anak: [Kolom(label: 'Jawaban lain', contoh: 'Isi jika tidak ada di pilihan', isi: _lain, maks: 200, onSelesai: FocusScope.of(context).unfocus)],
              ),
            if (galat != null) KotakGalat(galat),
          ],
        );
      },
    );
  }

  /// "Es penuh, layak 3 hari" ditampilkan dua baris.
  Widget _opsi(int i, String p) {
    final potong = p.indexOf(', layak ');
    return Pilihan(
      judul: potong < 0 ? p : p.substring(0, potong),
      keterangan: potong < 0 ? null : 'Layak ${p.substring(potong + 8)}',
      terpilih: _pilih[i] == p,
      onTap: () => setState(() => _pilih[i] = p),
    );
  }
}

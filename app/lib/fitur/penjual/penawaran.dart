import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/gerbang.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/tombol.dart';
import '../agen/data.dart';
import '../agen/langkah.dart';
import '../agen/model.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';
import 'penjual_ui.dart';

/// Rekomendasi yang masih menunggu persetujuan untuk satu produk.
Rekomendasi? rekomendasiUntuk(RunAgen? run, int produkId) => run?.produkId == produkId && run?.status == StatusRun.menungguPersetujuan ? run!.jawaban : null;

/// Layar 38. Jawaban baru terkirim setelah "Setujui dan kirim jawaban" ditekan.
class LayarPenawaran extends ConsumerStatefulWidget {
  const LayarPenawaran({super.key});

  @override
  ConsumerState<LayarPenawaran> createState() => _LayarPenawaranState();
}

class _LayarPenawaranState extends ConsumerState<LayarPenawaran> {
  /// Kosong berarti produk pertama.
  int? _produk;
  final _pilih = <int, String>{};
  final _tulis = TextEditingController();
  bool _lihatLangkah = false;

  @override
  void dispose() {
    _tulis.dispose();
    super.dispose();
  }

  Future<void> _jawab(RunAgen run) async {
    final tulis = _tulis.text.trim();
    final satu = run.pertanyaan.length == 1;
    final isi = [
      for (final (i, t) in run.pertanyaan.indexed)
        if (_pilih[i] != null) satu ? _pilih[i]! : '${t.teks} ${_pilih[i]}.',
      if (tulis.isNotEmpty) tulis,
    ].join(' ');
    if (await ref.read(agenProvider.notifier).jawab(isi) && mounted) {
      setState(_pilih.clear);
      _tulis.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(tawaranMasukProvider);
    final (run: semuaRun, :mengirim, :galat) = ref.watch(agenProvider);
    final agen = ref.read(agenProvider.notifier);
    final daftar = data.value ?? const <TawaranProduk>[];
    final t = daftar.where((d) => d.produk.id == _produk).firstOrNull ?? daftar.firstOrNull;
    final run = t != null && semuaRun?.produkId == t.produk.id ? semuaRun : null;
    final rekom = t == null ? null : rekomendasiUntuk(run, t.produk.id);
    final sibuk = mengirim || semuaRun?.status == StatusRun.berjalan;
    final tanya = run?.status == StatusRun.butuhJawaban ? run!.pertanyaan : const <Pertanyaan>[];

    return ListenableBuilder(
      listenable: _tulis,
      builder: (context, _) {
        final lengkap = _tulis.text.trim().isNotEmpty || (tanya.isNotEmpty && List.generate(tanya.length, (i) => _pilih[i] != null).every((v) => v));
        final dok = <Widget>[
          if (t == null || !t.adaYangMenunggu)
            ...const <Widget>[]
          else if (rekom != null)
            Tombol('Setujui dan kirim jawaban', kaca: true, memuat: mengirim, onTap: () => agen.setujuiJawaban(rekom))
          else if (tanya.isNotEmpty)
            Tombol('Kirim jawaban ke agen', kaca: true, memuat: mengirim, onTap: lengkap ? () => _jawab(run!) : null)
          else if (sibuk)
            const Tombol('Agen menilai penawaran', kaca: true, memuat: true, onTap: null)
          else
            Tombol('Minta agen menilai', kaca: true, onTap: () => agen.nilai(t.produk.id)),
        ];
        return Halaman(
          judul: 'Penawaran',
          akar: true,
          tab: dok.isEmpty ? '/toko/pesanan' : null,
          dok: dok,
          onSegarkan: () => ref.refresh(tawaranMasukProvider.future).then((_) {}, onError: (_) {}),
          isi: [
            const SegmenPesanan('/toko/penawaran'),
            ...tampilkan(
              data,
              onCobaLagi: () => ref.invalidate(tawaranMasukProvider),
              isi: (daftar) => t == null
                  ? const [Keadaan(ikon: 'tag', judul: 'Belum ada penawaran', keterangan: 'Tawaran harga dari pembeli muncul di sini.')]
                  : [
                      if (daftar.length > 1)
                        Keping(
                          pilihan: {for (final d in daftar) d.produk.id: d.produk.nama},
                          terpilih: t.produk.id,
                          onPilih: (id) => setState(() => _produk = id),
                        ),
                      ..._isi(t, run, rekom, tanya, sibuk),
                      if (galat != null) KotakGalat(galat),
                    ],
            ),
          ],
        );
      },
    );
  }

  List<Widget> _isi(TawaranProduk t, RunAgen? run, Rekomendasi? rekom, List<Pertanyaan> tanya, bool sibuk) {
    final w = context.w;
    final p = t.produk;
    final agen = ref.read(agenProvider.notifier);
    final bekerja = run?.status == StatusRun.berjalan;
    String jumlah(double n) => '${angka(n)} ${p.satuan}';
    return [
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(
            child: Text(p.nama, style: Teks.sub.copyWith(color: w.tinta2)),
          ),
          Expanded(
            flex: 2,
            child: Text(
              rekom != null
                  ? '${angka(rekom.terpakai)} dari ${jumlah(rekom.stok)} terpakai'
                  : (t.adaYangMenunggu ? 'Diminta ${jumlah(t.diminta)}, stok ${jumlah(t.stokBebas)}' : 'Belum dijanjikan ${jumlah(t.stokBebas)}'),
              textAlign: TextAlign.end,
              style: Teks.sub,
            ),
          ),
        ],
      ),
      if (rekom != null)
        BilahStok([
          for (final o in t.daftar)
            if (rekom.item[o.id] case final j? when j.keputusan != 'tolak' && rekom.stok > 0) (o.jumlah / rekom.stok, j.keputusan == 'balik'),
        ])
      else if (t.adaYangMenunggu)
        BilahStok([((t.stokBebas / t.diminta).clamp(0, 1).toDouble(), false)]),
      if (run != null && run.langkah.isNotEmpty && !bekerja && (rekom != null || tanya.isNotEmpty)) ...[
        Tekan(
          onTap: () => setState(() => _lihatLangkah = !_lihatLangkah),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    'Agen sudah menjalankan ${run.langkah.length} pemeriksaan',
                    style: Teks.sub.copyWith(color: w.utamaTinta, fontWeight: FontWeight.w600),
                  ),
                ),
                RotatedBox(
                  quarterTurns: _lihatLangkah ? 3 : 1,
                  child: Ikon('chev', ukuran: 15, warna: w.utamaTinta),
                ),
              ],
            ),
          ),
        ),
        if (_lihatLangkah) DaftarLangkah(run.langkah),
      ],
      for (final (i, q) in tanya.indexed) ...[
        const SizedBox(height: 18),
        Semantics(header: true, liveRegion: true, child: Text(q.teks, style: Teks.t3)),
        for (final s in q.pilihan) Pilihan(judul: s, terpilih: _pilih[i] == s, onTap: sibuk ? null : () => setState(() => _pilih[i] = s)),
      ],
      if (tanya.isNotEmpty)
        Grup(
          anak: [Kolom(label: 'Jawaban lain', isi: _tulis, contoh: 'Tulis di sini kalau tidak ada yang cocok', onSelesai: () {})],
        ),
      if (bekerja) DaftarLangkah(run!.langkah, bekerja: true),
      if (run?.status == StatusRun.gagal) KotakGalat(run!.alasanGagal ?? 'Agen mengalami gangguan. Coba lagi.'),
      const SizedBox(height: 22),
      Semantics(header: true, child: Text(rekom != null ? 'Rekomendasi agen' : (t.adaYangMenunggu ? 'Penawaran masuk' : 'Jawabanmu'), style: Teks.t3)),
      Grup(anak: [for (final o in t.daftar) _BarisTawaran(t, o, rekom?.item[o.id])]),
      SumberAcuan([p]),
      if (rekom != null) ...[
        Grup(anak: [Rincian('Perkiraan hasil', rupiah(rekom.hasil), tebal: true), Rincian('Sisa stok', jumlah(rekom.sisa))]),
        Gerbang(
          setelahSetuju: ['Jawaban terkirim ke ${rekom.item.length} pembeli', 'Penawaran yang diterima masuk keranjang pembeli dengan harga sepakat'],
          tidakAkan: const ['Menjual lebih dari stokmu', 'Mengirim jawaban sebelum kamu setuju'],
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 24,
          children: [
            Tautan('Nilai ulang', onTap: sibuk ? null : () => agen.nilai(p.id)),
            Tautan('Tolak rekomendasi', onTap: sibuk ? null : () => agen.tolak(rekom.id)),
          ],
        ),
      ] else if (t.adaYangMenunggu && run?.status != StatusRun.butuhJawaban && !bekerja)
        const Petunjuk('tag', 'Ketuk satu penawaran untuk menjawabnya sendiri, tanpa agen.'),
    ];
  }
}

class _BarisTawaran extends StatelessWidget {
  const _BarisTawaran(this.milik, this.tawaran, this.saran);

  final TawaranProduk milik;
  final TawaranMasuk tawaran;
  final JawabanTawar? saran;

  @override
  Widget build(BuildContext context) {
    final o = tawaran, p = milik.produk;
    return Baris(
      judul: o.pembeli,
      keterangan: '${angka(o.jumlah)} ${p.satuan}, ${rupiah(o.harga)}/${p.satuan}. ${o.kaliBelanja} kali belanja',
      bawah: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (p.acuan case final acuan?)
            Padding(
              padding: const EdgeInsets.only(top: 5, bottom: 2),
              child: GarisAcuan(harga: o.harga, acuan: acuan.harga),
            ),
          // Alasan agen menggantikan keterangan persen, supaya tidak dobel.
          if (saran?.alasan case final alasan?)
            Text(alasan, style: Teks.foot)
          else if (p.acuan case final acuan?)
            Text(GarisAcuan.banding(o.harga, acuan.harga), style: Teks.foot.copyWith(color: context.w.tinta2)),
        ],
      ),
      kanan: labelTawaran(o, saran),
      panah: false,
      onTap: () => context.push('/toko/penawaran/${o.id}'),
    );
  }
}

Widget? labelTawaran(TawaranMasuk o, JawabanTawar? saran) => switch ((o.status, saran?.keputusan)) {
  ('menunggu', 'terima') => const Label('Terima'),
  ('menunggu', 'balik') => Label(rupiah(saran!.hargaBalik!), gaya: GayaLabel.kuning),
  ('menunggu', 'tolak') => const Label('Tolak', gaya: GayaLabel.merah),
  ('menunggu', _) => const Label('Menunggu', gaya: GayaLabel.redup),
  ('balik', _) => Label('Ditawar ${rupiah(o.hargaBalik!)}', gaya: GayaLabel.kuning),
  ('sepakat', _) => Label('Sepakat ${rupiah(o.hargaBalik ?? o.harga)}'),
  ('tolak', _) => const Label('Ditolak', gaya: GayaLabel.merah),
  _ => const Label('Kedaluwarsa', gaya: GayaLabel.redup),
};

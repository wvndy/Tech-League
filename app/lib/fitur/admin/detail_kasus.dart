import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../agen/langkah.dart';
import '../agen/model.dart';
import '../belanja/model.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';
import 'kasus.dart';

/// Layar 56.
class LayarDetailKasus extends ConsumerStatefulWidget {
  const LayarDetailKasus({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarDetailKasus> createState() => _LayarDetailKasusState();
}

class _LayarDetailKasusState extends ConsumerState<LayarDetailKasus> {
  bool _mengirim = false;

  Future<void> _kerjakan(Future<void> Function(AksiAdmin) kerja, [String? pesan]) async {
    setState(() => _mengirim = true);
    try {
      await kerja(ref.read(aksiAdminProvider));
      if (mounted && pesan != null) tampilkanPesan(context, pesan);
    } on GalatApi catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _putuskan(DetailKasus d, {required bool kembali}) async {
    final yakin = await bukaLembar<bool>(
      context,
      judul: kembali ? 'Kembalikan dana?' : 'Teruskan dana?',
      isi: (context) => [
        Text(
          kembali
              ? '${rupiah(d.dana!)} (simulasi) kembali ke pembeli dan pesanan ditutup. Penjual tidak menerima dana.'
              : '${rupiah(d.dana!)} (simulasi) diteruskan dan pesanan selesai. Laporan pembeli ditutup.',
          style: Teks.sub.copyWith(color: context.w.tinta2),
        ),
        const SizedBox(height: 14),
        Tombol(kembali ? 'Ya, kembalikan dana' : 'Ya, teruskan dana', onTap: () => Navigator.pop(context, true)),
        const SizedBox(height: 8),
        Tombol('Batal', gaya: GayaTombol.kedua, onTap: () => Navigator.pop(context, false)),
      ],
    );
    if (yakin == true) await _kerjakan((a) => a.putuskan(d, kembali ? 'refund' : 'terus'), kembali ? 'Dana dikembalikan' : 'Dana diteruskan');
  }

  @override
  Widget build(BuildContext context) {
    final sumber = detailKasusProvider(widget.id);
    final data = ref.watch(sumber);
    final d = data.value;
    final bebas = d != null && !d.agenBekerja && !_mengirim;

    return Halaman(
      aksi: const TombolTindakan(),
      judul: d?.kasus.judul ?? 'Detail kasus',
      keterangan: d?.kasus.ringkasan,
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      dok: [
        if (d != null && d.kasus.terbuka)
          Row(
            spacing: 8,
            children: d.kasus.sengketa
                ? [
                    Expanded(
                      child: Tombol('Teruskan dana', kaca: true, gaya: GayaTombol.kedua, onTap: bebas ? () => _putuskan(d, kembali: false) : null),
                    ),
                    Expanded(child: Tombol('Kembalikan dana', kaca: true, onTap: bebas ? () => _putuskan(d, kembali: true) : null)),
                  ]
                : [
                    Expanded(
                      child: Tombol(
                        'Pantau saja',
                        kaca: true,
                        gaya: GayaTombol.kedua,
                        onTap: bebas ? () => _kerjakan((a) => a.arahkan(d.kasus, 'pantau'), 'Dicek lagi besok') : null,
                      ),
                    ),
                    Expanded(
                      child: Tombol(
                        'Tindak lanjuti',
                        kaca: true,
                        onTap: bebas && d.bisaDitindak ? () => _kerjakan((a) => a.arahkan(d.kasus, 'tindak'), 'Masuk daftar tindakan') : null,
                      ),
                    ),
                  ],
          ),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(sumber),
        tinggi: const [84, 200, 120],
        isi: (d) => [
          if (d.kasus.arahan case final arahan?) Petunjuk('check', '$arahan.'),
          if (d.kasus.produk case final p?) _Harga(p),
          if (d.ketidakpastian case final teks?) _BelumPasti(teks),
          if (d.foto case final foto?) _FotoBukti(foto),
          Grup(
            anak: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(children: [for (final (hal, isi) in d.bukti) _Bukti(hal, isi)]),
              ),
            ],
          ),
          if (d.usulan.isNotEmpty) ...[
            const JudulBagian('Usulan agen'),
            Grup(
              anak: [
                for (final u in d.usulan)
                  Baris(
                    judul: u.judul,
                    keterangan: u.alasan,
                    bawah: u.berisiko
                        ? const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Label('Berisiko, perlu konfirmasi', gaya: GayaLabel.kuning),
                          )
                        : null,
                  ),
              ],
            ),
          ],
          _KerjaAgen(d, onPeriksaLagi: _mengirim ? null : () => _kerjakan((a) => a.periksaLagi(d.kasus))),
        ],
      ),
    );
  }
}

class _Harga extends StatelessWidget {
  const _Harga(this.produk);

  final Produk produk;

  @override
  Widget build(BuildContext context) {
    final p = produk;
    final w = context.w;
    final kaki = Teks.foot.copyWith(color: w.tinta2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text.rich(
          TextSpan(
            text: rupiah(p.harga),
            style: Teks.besar,
            children: [
              TextSpan(
                text: ' /${p.satuan}',
                style: Teks.sub.copyWith(color: w.tinta2),
              ),
            ],
          ),
        ),
        if (p.acuan case final acuan?) ...[
          const SizedBox(height: 10),
          GarisAcuan(harga: p.harga, acuan: acuan.harga, besar: true),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 12,
            children: [
              Flexible(child: Text(GarisAcuan.banding(p.harga, acuan.harga), style: kaki)),
              Flexible(child: Text('Acuan ${rupiah(acuan.harga)}', style: kaki)),
            ],
          ),
          const SizedBox(height: 4),
          Text('Sumber acuan: ${acuan.sumber}, ${acuan.tanggal}', style: kaki),
        ],
      ],
    );
  }
}

class _BelumPasti extends StatelessWidget {
  const _BelumPasti(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(color: context.w.kuningLembut, borderRadius: BorderRadius.circular(22)),
    child: Text.rich(
      TextSpan(
        text: 'Bukti belum cukup. ',
        style: Teks.sub.copyWith(color: context.w.kuningTinta, fontWeight: FontWeight.w700),
        children: [
          TextSpan(
            text: teks,
            style: const TextStyle(fontWeight: FontWeight.w400),
          ),
        ],
      ),
    ),
  );
}

class _FotoBukti extends StatelessWidget {
  const _FotoBukti(this.alamat);

  final String alamat;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Image.network(
          alamat,
          height: 210,
          width: double.infinity,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          semanticLabel: 'Foto bukti dari pembeli',
          errorBuilder: (_, _, _) => Container(
            height: 120,
            color: w.isian,
            alignment: Alignment.center,
            child: Text('Foto bukti belum bisa dimuat', style: Teks.sub.copyWith(color: w.tinta2)),
          ),
          frameBuilder: (_, gambar, bingkai, _) => bingkai == null ? Container(height: 210, color: w.isian) : gambar,
        ),
      ),
    );
  }
}

class _Bukti extends StatelessWidget {
  const _Bukti(this.hal, this.isi);

  final String hal, isi;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Expanded(
            flex: 2,
            child: Text(hal, style: Teks.sub.copyWith(color: context.w.tinta2)),
          ),
          Expanded(
            flex: 3,
            child: Text(isi, style: Teks.sub, textAlign: TextAlign.end),
          ),
        ],
      ),
    ),
  );
}

/// Langkah agen. Terbuka selama agen bekerja, lalu bisa dilipat.
class _KerjaAgen extends StatefulWidget {
  const _KerjaAgen(this.detail, {required this.onPeriksaLagi});

  final DetailKasus detail;
  final VoidCallback? onPeriksaLagi;

  @override
  State<_KerjaAgen> createState() => _KerjaAgenState();
}

class _KerjaAgenState extends State<_KerjaAgen> {
  bool _buka = false;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final d = widget.detail;
    final run = d.run;
    final bekerja = d.agenBekerja;
    final galat = d.galatAgen ?? (run?.status == StatusRun.gagal ? run!.alasanGagal ?? 'Agen gagal memeriksa kasus ini.' : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bekerja)
          const JudulBagian('Agen mengumpulkan bukti')
        else if (run != null && run.langkah.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Semantics(
              expanded: _buka,
              child: Tekan(
                onTap: () => setState(() => _buka = !_buka),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text(
                          'Agen menjalankan ${run.langkah.length} pemeriksaan',
                          style: Teks.sub.copyWith(color: w.utamaTinta, fontWeight: FontWeight.w600),
                        ),
                      ),
                      RotatedBox(
                        quarterTurns: _buka ? 3 : 1,
                        child: Ikon('chev', ukuran: 15, warna: w.utamaTinta),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (run != null && (bekerja || _buka)) DaftarLangkah(run.langkah, bekerja: bekerja),
        if (galat != null) KotakGalat(galat),
        if (d.kasus.terbuka && galat != null) ...[const SizedBox(height: 10), Tombol('Periksa lagi', gaya: GayaTombol.kedua, onTap: widget.onPeriksaLagi)],
      ],
    );
  }
}

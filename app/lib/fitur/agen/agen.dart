import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/kaca.dart';
import '../../komponen/percakapan.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'daftar_barang.dart';
import 'data.dart';
import 'langkah.dart';
import 'model.dart';

const _contoh = ['Apa aja yang ada?', '20 kg kakap dan 10 kg cabai rawit untuk hari Jumat', 'Telur 5 kg untuk besok'];

/// Layar 12. Semua langkah berasal dari tool yang dijalankan server.
class LayarAgen extends ConsumerStatefulWidget {
  const LayarAgen({super.key, this.tulis = false});

  /// Papan ketik langsung terbuka, dipakai kartu di Beranda.
  final bool tulis;

  @override
  ConsumerState<LayarAgen> createState() => _LayarAgenState();
}

class _LayarAgenState extends ConsumerState<LayarAgen> {
  final _teks = TextEditingController();
  final _gulir = ScrollController();

  @override
  void initState() {
    super.initState();
    // Kembali ke tab ini langsung menuju bagian terakhir percakapan.
    if (ref.read(agenProvider).run != null) _keBawah();
  }

  @override
  void dispose() {
    _teks.dispose();
    _gulir.dispose();
    super.dispose();
  }

  Future<void> _kirim(String teks) async {
    final isi = teks.trim();
    final agen = ref.read(agenProvider.notifier);
    final run = ref.read(agenProvider).run;
    if (isi.isEmpty) return;
    final berhasil = await switch (run?.status) {
      StatusRun.butuhJawaban => agen.jawab(isi),
      // Menulis saat draf menunggu berarti meminta perubahan.
      StatusRun.menungguPersetujuan => agen.mulai(isi, lanjutkan: run!.id),
      _ => agen.mulai(isi),
    };
    // Tulisan yang gagal terkirim tidak hilang.
    if (berhasil && mounted) _teks.clear();
  }

  void _keBawah() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_gulir.hasClients) _gulir.animateTo(_gulir.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(agenProvider, (lama, baru) {
      if (lama?.run?.langkah.length != baru.run?.langkah.length || lama?.run?.status != baru.run?.status || baru.galat != null) _keBawah();
    });
    final (:run, :mengirim, :galat) = ref.watch(agenProvider);
    final sibuk = mengirim || run?.status == StatusRun.berjalan;
    final satuTanya = run != null && run.pertanyaan.length == 1;
    final saran = run == null ? _contoh : (satuTanya ? run.pertanyaan.single.pilihan : const <String>[]);

    return Halaman(
      judul: 'JALA AI',
      akar: true,
      tab: '/ai',
      gulir: _gulir,
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (run != null && !sibuk) TombolBulat('refresh', label: 'Percakapan baru', onTap: ref.read(agenProvider.notifier).baru),
          const TombolKeranjang(),
        ],
      ),
      melayang: KotakTulis(
        teks: _teks,
        fokus: widget.tulis,
        saran: sibuk ? const [] : saran,
        petunjuk: switch (run?.status) {
          StatusRun.butuhJawaban => run!.temuan.isEmpty ? 'Tulis jawaban' : 'Tulis pesan',
          StatusRun.menungguPersetujuan => 'Tulis perubahan',
          StatusRun.berjalan => 'Agen sedang bekerja',
          _ => 'Tulis kebutuhanmu',
        },
        onKirim: sibuk ? null : _kirim,
      ),
      isi: [
        if (run == null) const GelembungLawan('Mau belanja apa?'),
        if (run != null) ..._percakapan(context, run),
        if (galat != null) KotakGalat(galat),
      ],
    );
  }

  List<Widget> _percakapan(BuildContext context, RunAgen run) {
    final agen = ref.read(agenProvider.notifier);
    final isi = <Widget>[GelembungSaya(run.masukan)];
    var sampai = 0;
    for (final r in run.riwayat) {
      final bagian = run.langkah.where((l) => l.id > sampai && l.id <= r.setelah).toList();
      if (bagian.isNotEmpty) isi.add(DaftarLangkah(bagian));
      isi.addAll([GelembungLawan(r.teks), GelembungSaya(r.jawaban)]);
      sampai = r.setelah;
    }
    final sisa = run.langkah.where((l) => l.id > sampai).toList();
    final bekerja = run.status == StatusRun.berjalan;
    if (sisa.isNotEmpty || bekerja) isi.add(DaftarLangkah(sisa, bekerja: bekerja));
    for (final t in run.pertanyaan) {
      isi.add(GelembungLawan(t.teks));
    }
    if (run.temuan.isNotEmpty) isi.add(DaftarBarang(run.temuan));

    final draf = run.draf;
    isi.addAll(switch (run.status) {
      StatusRun.butuhJawaban when run.pertanyaan.length > 1 => [_Aksi('Jawab pertanyaan', onTap: () => context.push('/ai/sesuaikan'))],
      StatusRun.menungguPersetujuan when draf != null => [
        _Kartu(
          judul: 'Draf siap diperiksa',
          isi: '${draf.item.length} barang dari ${draf.perPenjual.length} penjual, total ${rupiah(draf.total)}. Belum ada pesanan yang dibuat.',
          aksi: _Aksi('Periksa draf', onTap: () => context.push('/ai/draf')),
        ),
      ],
      StatusRun.disetujui when draf?.pesanan != null => [
        _Kartu(
          judul: 'Pesanan ${draf!.pesanan!.kode} dibuat',
          isi:
              'Total ${rupiah(draf.total)}, menunggu pembayaran sampai ${draf.pesanan!.bayarSebelum}. Lewat dari itu pesanan batal sendiri dan stoknya kembali ke penjual.',
          aksi: _Aksi('Bayar sekarang', onTap: () => context.push('/pesanan/${draf.pesanan!.id}/bayar')),
        ),
      ],
      StatusRun.ditolak => [const GelembungLawan('Draf ditolak. Tidak ada pesanan yang dibuat.')],
      StatusRun.gagal => [
        KotakGalat(run.alasanGagal ?? 'Agen mengalami gangguan. Coba lagi.'),
        _Aksi('Coba lagi', onTap: ref.watch(agenProvider).mengirim ? null : () => agen.mulai(run.masukan, lanjutkan: run.id)),
      ],
      _ => const [],
    });
    return isi;
  }
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.judul, required this.isi, this.aksi});

  final String judul, isi;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: context.w.permukaan, borderRadius: BorderRadius.circular(26)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text(judul, style: Teks.hl),
          Text(isi, style: Teks.sub.copyWith(color: context.w.tinta2)),
          ?aksi,
        ],
      ),
    ),
  );
}

class _Aksi extends StatelessWidget {
  const _Aksi(this.label, {required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Tekan(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(color: context.w.utama, borderRadius: BorderRadius.circular(22)),
          child: Text(
            label,
            style: Teks.sub.copyWith(color: context.w.diUtama, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ),
  );
}

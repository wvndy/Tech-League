import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/kaca.dart';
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
      melayang: _Penulis(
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
        const SizedBox(height: 14),
        const Text(
          'Tulis kebutuhanmu dengan bahasa sehari-hari. Aku cari penjual, cek stok dan harga, lalu susun drafnya. Kamu yang menyetujui dan membayar.',
          style: Teks.isi,
        ),
        if (run != null) ..._percakapan(context, run),
        if (galat != null) KotakGalat(galat),
      ],
    );
  }

  List<Widget> _percakapan(BuildContext context, RunAgen run) {
    final agen = ref.read(agenProvider.notifier);
    final isi = <Widget>[_Pesanku(run.masukan)];
    var sampai = 0;
    for (final r in run.riwayat) {
      final bagian = run.langkah.where((l) => l.id > sampai && l.id <= r.setelah).toList();
      if (bagian.isNotEmpty) isi.add(DaftarLangkah(bagian));
      isi.addAll([_PesanAgen(r.teks), _Pesanku(r.jawaban)]);
      sampai = r.setelah;
    }
    final sisa = run.langkah.where((l) => l.id > sampai).toList();
    final bekerja = run.status == StatusRun.berjalan;
    if (sisa.isNotEmpty || bekerja) isi.add(DaftarLangkah(sisa, bekerja: bekerja));
    for (final t in run.pertanyaan) {
      isi.add(_PesanAgen(t.teks));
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
      StatusRun.ditolak => [const _PesanAgen('Draf ditolak. Tidak ada pesanan yang dibuat.')],
      StatusRun.gagal => [
        KotakGalat(run.alasanGagal ?? 'Agen mengalami gangguan. Coba lagi.'),
        _Aksi('Coba lagi', onTap: ref.watch(agenProvider).mengirim ? null : () => agen.mulai(run.masukan, lanjutkan: run.id)),
      ],
      _ => const [],
    });
    return isi;
  }
}

class _Pesanku extends StatelessWidget {
  const _Pesanku(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Container(
      margin: const EdgeInsets.only(top: 18, left: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: context.w.utama,
        borderRadius: const BorderRadius.all(Radius.circular(22)).copyWith(bottomRight: const Radius.circular(6)),
      ),
      child: Text(teks, style: Teks.isi.copyWith(color: context.w.diUtama)),
    ),
  );
}

/// Gelembung agen, berpasangan dengan gelembung pengguna di sisi kanan.
class _PesanAgen extends StatelessWidget {
  const _PesanAgen(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 12, right: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: context.w.permukaan,
          borderRadius: const BorderRadius.all(Radius.circular(22)).copyWith(bottomLeft: const Radius.circular(6)),
        ),
        child: Text(teks, style: Teks.isi),
      ),
    ),
  );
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

/// Kotak tulis kaca di atas tab bar, dengan pilihan jawaban di atasnya.
class _Penulis extends StatelessWidget {
  const _Penulis({required this.teks, required this.fokus, required this.saran, required this.petunjuk, required this.onKirim});

  final TextEditingController teks;
  final bool fokus;
  final List<String> saran;
  final String petunjuk;
  final ValueChanged<String>? onKirim;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (saran.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              spacing: 8,
              children: [
                for (final s in saran)
                  Tekan(
                    onTap: onKirim == null ? null : () => onKirim!(s),
                    child: Container(
                      constraints: BoxConstraints(minHeight: 44, maxWidth: MediaQuery.sizeOf(context).width - 72),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: w.permukaan,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: w.garis),
                      ),
                      child: Text(s, style: Teks.sub.copyWith(fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
          ),
        KacaJala(
          radius: 26,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: teks,
                    autofocus: fokus,
                    enabled: onKirim != null,
                    maxLength: 500,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: onKirim,
                    style: Teks.isi.copyWith(color: w.tinta),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      counterText: '',
                      hintText: petunjuk,
                      hintStyle: Teks.isi.copyWith(color: w.tinta2),
                    ),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: teks,
                  builder: (context, isi, _) {
                    final aktif = onKirim != null && isi.text.trim().isNotEmpty;
                    return Tekan(
                      label: 'Kirim',
                      onTap: aktif ? () => onKirim!(isi.text) : null,
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: aktif ? w.utama : w.isian, shape: BoxShape.circle),
                        child: Ikon('send', warna: aktif ? w.diUtama : w.tinta2),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

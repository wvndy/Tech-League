import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../inti/peran.dart';
import '../../../inti/sesi.dart';
import '../../../inti/tema.dart';
import '../../../komponen/daftar.dart';
import '../../../komponen/halaman.dart';
import '../../../komponen/ikon.dart';
import '../../../komponen/kolom.dart';
import '../../../komponen/kotak_foto.dart';
import '../../../komponen/lembar.dart';
import '../../../komponen/tombol.dart';
import '../../agen/data.dart';
import '../../agen/langkah.dart';
import '../../agen/model.dart';
import '../../pesanan/data.dart';
import 'bahan.dart';
import 'draf_offline.dart';

/// Layar 34. Foto dan cerita penjual dibaca agen di server.
class LayarBuatListing extends ConsumerStatefulWidget {
  const LayarBuatListing({super.key});

  @override
  ConsumerState<LayarBuatListing> createState() => _LayarBuatListingState();
}

class _LayarBuatListingState extends ConsumerState<LayarBuatListing> {
  static const _maksDetik = 60;

  late final _teks = TextEditingController(text: ref.read(bahanProvider).teks);
  late bool _ketik = _teks.text.isNotEmpty;
  bool _merekam = false, _sibukRekam = false;
  final _volume = <double>[];
  StreamSubscription<double>? _dengar;
  Timer? _batas;

  @override
  void initState() {
    super.initState();
    _teks.addListener(() => ref.read(bahanProvider.notifier).teks(_teks.text));
  }

  @override
  void dispose() {
    _batas?.cancel();
    _dengar?.cancel();
    _teks.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    final ambil = await bukaLembar<AmbilFoto>(
      context,
      judul: 'Foto barang',
      isi: (lembar) => [
        Grup(
          anak: [
            Baris(ikon: 'cam', judul: 'Buka kamera', onTap: () => Navigator.pop(lembar, ref.read(kameraProvider))),
            Baris(ikon: 'grid', judul: 'Pilih dari galeri', onTap: () => Navigator.pop(lembar, ref.read(galeriProvider))),
          ],
        ),
      ],
    );
    if (ambil == null) return;
    try {
      final foto = await ambil();
      if (foto != null && mounted) ref.read(bahanProvider.notifier).foto(foto);
    } on PlatformException {
      if (mounted) tampilkanPesan(context, 'Foto tidak bisa dibuka. Periksa izin kamera di pengaturan HP.');
    }
  }

  Future<void> _tekanMik() async {
    if (_sibukRekam) return;
    _sibukRekam = true;
    try {
      await (_merekam ? _selesai() : _mulai());
    } on PlatformException {
      if (mounted) _pindahKetik('Mikrofon tidak bisa dipakai. Ketik saja ceritanya.');
    } finally {
      _sibukRekam = false;
    }
  }

  Future<void> _mulai() async {
    final perekam = ref.read(perekamProvider);
    final boleh = await perekam.mulai();
    if (!mounted) return;
    if (!boleh) return _pindahKetik('Izin mikrofon ditolak. Ketik saja ceritanya.');
    ref.read(bahanProvider.notifier).suara(null);
    setState(() {
      _merekam = true;
      _volume.clear();
    });
    _dengar = perekam.volume.listen((v) => setState(() => _volume.add(v)));
    _batas = Timer(const Duration(seconds: _maksDetik), _tekanMik);
  }

  Future<void> _selesai() async {
    _batas?.cancel();
    unawaited(_dengar?.cancel());
    final suara = await ref.read(perekamProvider).selesai();
    if (!mounted) return;
    setState(() => _merekam = false);
    if (suara == null) return tampilkanPesan(context, 'Suara tidak terekam. Coba lagi.');
    ref.read(bahanProvider.notifier).suara(suara);
  }

  void _pindahKetik(String pesan) {
    _batas?.cancel();
    _dengar?.cancel();
    setState(() {
      _merekam = false;
      _ketik = true;
    });
    tampilkanPesan(context, pesan);
  }

  /// Tanpa sinyal, bahannya bisa disimpan dulu lalu dikirim dari Draf offline.
  Future<void> _simpanDraf(Bahan bahan) async {
    await simpanDraf(ref, foto: bahan.foto!, suara: _ketik ? null : bahan.suara, teks: _ketik ? bahan.teks.trim() : '');
    if (!mounted) return;
    _ulang();
    tampilkanPesan(context, 'Disimpan di Draf offline');
  }

  void _ulang() {
    ref.read(listingProvider.notifier).baru();
    ref.read(bahanProvider.notifier).kosongkan();
    _teks.clear();
    setState(() {
      _ketik = false;
      _volume.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Tetap hidup selama layar ini terbuka, supaya rekaman tidak terputus.
    ref.watch(perekamProvider);
    final bahan = ref.watch(bahanProvider);
    final (:run, :mengirim, :galat) = ref.watch(listingProvider);
    final petani = ref.watch(sesiProvider)?.peran != Peran.nelayan;

    ref.listen(listingProvider, (lama, baru) {
      if (lama?.run?.status == baru.run?.status || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      if (baru.run?.status == StatusRun.butuhJawaban) context.push('/toko/listing/lengkapi');
      if (baru.run?.status == StatusRun.menungguPersetujuan) context.push('/toko/listing/draf');
    });

    final status = run?.status;
    final bekerja = status == StatusRun.berjalan;
    final terkunci = mengirim || bekerja || status == StatusRun.butuhJawaban || status == StatusRun.menungguPersetujuan;
    final cerita = _ketik ? bahan.teks.trim().length >= 3 : bahan.suara != null;
    final siap = bahan.foto != null && cerita && !_merekam;
    void baca() => ref.read(listingProvider.notifier).bacaListing(bahan.foto!, suara: _ketik ? null : bahan.suara, teks: bahan.teks.trim());

    return Halaman(
      judul: 'Listing baru',
      akar: true,
      tab: '/toko/listing',
      aksi: run == null || mengirim || bekerja ? null : TombolBulat('refresh', label: 'Mulai dari awal', onTap: _ulang),
      melayang: switch (status) {
        _ when mengirim || bekerja => Tombol(mengirim ? 'Mengirim' : 'Agen membaca', kaca: true, memuat: true, onTap: null),
        StatusRun.butuhJawaban => Tombol('Jawab pertanyaan agen', kaca: true, onTap: () => context.push('/toko/listing/lengkapi')),
        StatusRun.menungguPersetujuan => Tombol('Periksa draf', kaca: true, onTap: () => context.push('/toko/listing/draf')),
        _ => Tombol(
          bahan.foto == null
              ? 'Ambil foto dulu'
              : !siap
              ? 'Ceritakan barangnya dulu'
              : status == StatusRun.gagal
              ? 'Coba lagi'
              : (_ketik ? 'Baca foto dan cerita' : 'Baca foto dan suara'),
          kaca: true,
          onTap: siap ? baca : null,
        ),
      },
      isi: [
        KotakFoto(bahan.foto, judul: petani ? 'Foto hasil panen' : 'Foto hasil tangkapan', onTap: terkunci ? null : _ambilFoto),
        if (_ketik)
          Grup(
            anak: [
              if (terkunci)
                Baris(judul: 'Ceritamu', keterangan: run?.masukan ?? bahan.teks)
              else
                Kolom(
                  label: 'Ceritakan barangnya',
                  contoh: petani ? 'Cabai rawit 25 kg, dipanen kemarin sore, di ruang teduh' : 'Selar kuning 30 kg, ditangkap tadi subuh, es penuh',
                  isi: _teks,
                  banyakBaris: true,
                  maks: 500,
                ),
            ],
          )
        else
          _KartuSuara(
            merekam: _merekam,
            volume: _volume,
            keterangan: _merekam
                ? 'Mendengarkan. Tekan lagi untuk selesai.'
                : (run?.masukan ?? '').isNotEmpty
                ? '“${run!.masukan}”'
                : bahan.suara != null
                ? 'Suara terekam. Tekan mikrofon untuk mengulang.'
                : 'Sebut jenis, jumlah, satuan, penyimpanan, dan waktu ${petani ? 'panen' : 'tangkap'}.',
            onTap: terkunci ? null : _tekanMik,
          ),
        if (!terkunci && !_merekam) Tautan(_ketik ? 'Pakai suara' : 'Ketik saja', onTap: () => setState(() => _ketik = !_ketik)),
        if (run != null && (run.langkah.isNotEmpty || bekerja)) DaftarLangkah(run.langkah, bekerja: bekerja),
        if (status == StatusRun.gagal) KotakGalat(run!.alasanGagal ?? 'Agen mengalami gangguan. Coba lagi.'),
        if (status == StatusRun.ditolak) const Petunjuk('check', 'Draf ditolak. Tidak ada produk yang terbit.'),
        if (galat != null) KotakGalat(galat),
        if (galat != null && siap && ref.read(listingProvider.notifier).tanpaSinyal) Tautan('Simpan sebagai draf offline', onTap: () => _simpanDraf(bahan)),
      ],
    );
  }
}

class _KartuSuara extends StatelessWidget {
  const _KartuSuara({required this.merekam, required this.volume, required this.keterangan, required this.onTap});

  final bool merekam;
  final List<double> volume;
  final String keterangan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Grup(
      anak: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                spacing: 14,
                children: [
                  Tekan(
                    label: merekam ? 'Selesai merekam' : 'Rekam suara',
                    onTap: onTap,
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: merekam ? w.merah : (onTap == null ? w.isian : w.utama), shape: BoxShape.circle),
                      child: merekam
                          ? Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(color: w.diUtama, borderRadius: BorderRadius.circular(4)),
                            )
                          : Ikon('mic', warna: onTap == null ? w.tinta2 : w.diUtama),
                    ),
                  ),
                  Expanded(
                    child: CustomPaint(size: const Size(double.infinity, 36), painter: _Gelombang([...volume], w.utama, w.isian2)),
                  ),
                ],
              ),
              Semantics(
                liveRegion: true,
                child: Text(keterangan, style: Teks.sub.copyWith(color: w.tinta2)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Batang mengikuti volume mikrofon. Tanpa rekaman, hanya titik datar.
class _Gelombang extends CustomPainter {
  const _Gelombang(this.volume, this.nyala, this.redup);

  static const _jarak = 7.0;

  final List<double> volume;
  final Color nyala, redup;

  @override
  void paint(Canvas canvas, Size size) {
    final banyak = size.width ~/ _jarak;
    final mulai = volume.length > banyak ? volume.length - banyak : 0;
    for (var i = 0; i < banyak; i++) {
      final v = mulai + i < volume.length ? volume[mulai + i] : null;
      final tinggi = 4 + (v ?? 0) * (size.height - 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(i * _jarak + 1.5, size.height / 2), width: 3, height: tinggi), const Radius.circular(1.5)),
        Paint()..color = v == null ? redup : nyala,
      );
    }
  }

  @override
  bool shouldRepaint(_Gelombang lama) => lama.volume.length != volume.length || lama.nyala != nyala;
}

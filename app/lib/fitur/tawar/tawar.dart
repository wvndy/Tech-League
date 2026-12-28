import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../akun/formulir.dart';
import '../belanja/data.dart';
import '../belanja/model.dart';
import '../belanja/produk_ui.dart';

/// Batas yang sama diperiksa lagi oleh server.
const minTawar = 10;

/// Penawaran milik pembeli. [status]: menunggu, balik, sepakat, tolak, atau kedaluwarsa.
typedef Tawaran = ({int id, Produk produk, double jumlah, int harga, int? hargaBalik, String status});

final tawaranSayaProvider = AsyncNotifierProvider<PengaturTawaran, List<Tawaran>>(PengaturTawaran.new);

class PengaturTawaran extends AsyncNotifier<List<Tawaran>> {
  @override
  Future<List<Tawaran>> build() async {
    ref.watch(sesiProvider);
    return _baca(await ref.read(apiProvider).ambil('/penawaran'));
  }

  Future<void> ajukan(int produkId, double jumlah, int harga) => _kirim('/penawaran', {'produk_id': produkId, 'jumlah': jumlah, 'harga': harga});

  /// [tindakan]: batal, terima, atau tolak.
  Future<void> jawab(int id, String tindakan) async {
    try {
      await _kirim('/penawaran/$id/$tindakan');
    } on GalatApi {
      // Statusnya bisa sudah berubah di server.
      ref.invalidateSelf();
      rethrow;
    } finally {
      ref.invalidate(keranjangProvider);
    }
  }

  Future<void> _kirim(String jalur, [Map<String, dynamic>? isi]) async => state = AsyncData(_baca(await ref.read(apiProvider).kirim(jalur, isi)));

  List<Tawaran> _baca(Map<String, dynamic> j) => [
    for (final t in (j['data'] as List).cast<Map<String, dynamic>>())
      (
        id: t['id'] as int,
        produk: Produk.dariJson(t['produk'] as Map<String, dynamic>),
        jumlah: (t['jumlah'] as num).toDouble(),
        harga: t['harga'] as int,
        hargaBalik: t['harga_balik'] as int?,
        status: t['status'] as String,
      ),
  ];
}

Future<void> bukaTawaran(BuildContext context, Produk p) async {
  final terkirim = await bukaLembar<bool>(context, judul: 'Ajukan penawaran', isi: (_) => [_FormTawar(p)]);
  if (terkirim == true && context.mounted) tampilkanPesan(context, 'Penawaran terkirim ke ${p.penjual.nama}');
}

class _FormTawar extends ConsumerStatefulWidget {
  const _FormTawar(this.produk);

  final Produk produk;

  @override
  ConsumerState<_FormTawar> createState() => _FormTawarState();
}

class _FormTawarState extends KeadaanFormulir<_FormTawar> {
  late final _jumlah = TextEditingController(text: '$minTawar');
  late final _harga = TextEditingController(text: '${(widget.produk.harga * .95 / 500).round() * 500}');

  @override
  void dispose() {
    _jumlah.dispose();
    _harga.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final p = widget.produk;
    final jumlah = bacaAngka(_jumlah.text), harga = bacaAngka(_harga.text)?.round();
    final min = (p.harga * .6).ceil();
    if (!periksa({
      'jumlah': jumlah == null || jumlah < minTawar || jumlah > p.stok ? 'Minimal $minTawar, paling banyak stok ${angka(p.stok)}' : null,
      'harga': harga == null || harga < min || harga > p.harga ? 'Isi antara ${rupiah(min)} dan ${rupiah(p.harga)}' : null,
    })) {
      return;
    }
    await kirim(() async {
      await ref.read(tawaranSayaProvider.notifier).ajukan(p.id, jumlah!, harga!);
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.produk;
    final acuan = p.acuan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Harga jual ${rupiah(p.harga)}/${p.satuan}${acuan == null ? '' : ', acuan ${rupiah(acuan.harga)}. Sumber: ${acuan.sumber}, ${acuan.tanggal}'}',
          style: Teks.sub.copyWith(color: context.w.tinta2),
        ),
        if (acuan != null) GarisAcuan(harga: p.harga, acuan: acuan.harga),
        Grup(
          anak: [
            Kolom(label: 'Jumlah (${p.satuan})', isi: _jumlah, jenis: const TextInputType.numberWithOptions(decimal: true), galat: galat['jumlah']),
            Kolom(label: 'Harga tawaran per ${p.satuan}', isi: _harga, jenis: TextInputType.number, galat: galat['harga'], onSelesai: _simpan),
          ],
        ),
        if (galatUmum != null) KotakGalat(galatUmum!),
        const Petunjuk('clock', 'Jika sepakat, produk masuk keranjangmu dengan harga itu dan berlaku 48 jam.'),
        const SizedBox(height: 14),
        Tombol(memuat ? 'Mengirim' : 'Kirim penawaran', memuat: memuat, onTap: _simpan),
      ],
    );
  }
}

/// Bagian "Penawaranmu" di atas daftar pesanan. Tidak tampil jika belum pernah menawar.
class PenawaranSaya extends ConsumerWidget {
  const PenawaranSaya({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(tawaranSayaProvider);
    if (data.hasError && !data.hasValue) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KotakGalat('Penawaran belum bisa dimuat. ${pesanGalat(data.error!)}'),
          Tautan('Muat penawaran lagi', onTap: () => ref.invalidate(tawaranSayaProvider)),
        ],
      );
    }
    final daftar = data.value ?? const [];
    if (daftar.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JudulBagian('Penawaranmu'),
        for (final t in daftar) Grup(key: ValueKey(t.id), anak: [_BarisTawaran(t)]),
        // Garis harga hanya muncul di tawar balik, jadi sumbernya juga.
        SumberAcuan([
          for (final t in daftar)
            if (t.status == 'balik') t.produk,
        ]),
      ],
    );
  }
}

class _BarisTawaran extends ConsumerStatefulWidget {
  const _BarisTawaran(this.tawaran);

  final Tawaran tawaran;

  @override
  ConsumerState<_BarisTawaran> createState() => _BarisTawaranState();
}

class _BarisTawaranState extends ConsumerState<_BarisTawaran> {
  bool _sibuk = false;

  Future<void> _jawab(String tindakan, String pesan) async {
    setState(() => _sibuk = true);
    try {
      await ref.read(tawaranSayaProvider.notifier).jawab(widget.tawaran.id, tindakan);
      if (mounted) tampilkanPesan(context, pesan);
    } on GalatApi catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tawaran, p = t.produk;
    final harga = t.hargaBalik ?? t.harga;
    VoidCallback? aksi(String tindakan, String pesan) => _sibuk ? null : () => _jawab(tindakan, pesan);
    final kaki = Teks.foot.copyWith(color: context.w.tinta2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Baris(
          depan: ClipRRect(borderRadius: BorderRadius.circular(15), child: FotoProduk(p, ukuran: 52)),
          judul: p.nama,
          keterangan: '${angka(t.jumlah)} ${p.satuan}, kamu tawar ${rupiah(t.harga)}/${p.satuan}',
          kanan: switch (t.status) {
            'menunggu' => const Label('Menunggu penjual', gaya: GayaLabel.redup),
            'balik' => const Label('Ditawar balik', gaya: GayaLabel.kuning),
            'sepakat' => const Label('Sepakat'),
            'tolak' => const Label('Ditolak', gaya: GayaLabel.merah),
            _ => const Label('Kedaluwarsa', gaya: GayaLabel.redup),
          },
        ),
        if (t.status == 'balik')
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (p.acuan case final acuan?) GarisAcuan(harga: harga, acuan: acuan.harga, besar: true),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    Flexible(child: Text('${p.penjual.nama} minta ${rupiah(harga)}', style: kaki)),
                    if (p.acuan case final acuan?) Flexible(child: Text('Acuan ${rupiah(acuan.harga)}', style: kaki)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Tombol('Tolak', gaya: GayaTombol.kedua, onTap: aksi('tolak', 'Tawar balik ditolak')),
                    ),
                    Expanded(
                      child: Tombol('Terima ${rupiah((harga * t.jumlah).round())}', onTap: aksi('terima', '${p.nama} masuk keranjang dengan harga sepakat')),
                    ),
                  ],
                ),
              ],
            ),
          )
        else if (t.status == 'menunggu' || t.status == 'sepakat')
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: t.status == 'menunggu'
                  ? TombolAksi('Batalkan', onTap: aksi('batal', 'Penawaran dibatalkan'))
                  : TombolAksi('Buka keranjang', onTap: () => context.push('/keranjang')),
            ),
          ),
      ],
    );
  }
}

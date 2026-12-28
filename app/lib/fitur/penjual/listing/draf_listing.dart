import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../inti/format.dart';
import '../../../inti/tema.dart';
import '../../../komponen/daftar.dart';
import '../../../komponen/garis_acuan.dart';
import '../../../komponen/gerbang.dart';
import '../../../komponen/halaman.dart';
import '../../../komponen/keadaan.dart';
import '../../../komponen/kolom.dart';
import '../../../komponen/kotak_foto.dart';
import '../../../komponen/lembar.dart';
import '../../../komponen/pengatur_jumlah.dart';
import '../../../komponen/tombol.dart';
import '../../agen/data.dart';
import '../../agen/model.dart';
import '../../belanja/produk_ui.dart';
import 'bahan.dart';
import '../penjual_ui.dart';

/// Layar 36. Produk baru tersimpan setelah "Terbitkan" ditekan.
class LayarDrafListing extends ConsumerStatefulWidget {
  const LayarDrafListing({super.key});

  @override
  ConsumerState<LayarDrafListing> createState() => _LayarDrafListingState();
}

class _LayarDrafListingState extends ConsumerState<LayarDrafListing> {
  static const _langkah = 1000;

  /// Kosong sampai penjual mengubahnya, supaya mengikuti draf.
  int? _harga;

  Future<void> _terbitkan(DrafListing l, int harga) async {
    final agen = ref.read(listingProvider.notifier);
    var draf = l;
    if (harga != l.harga) {
      if (!await agen.ubahHarga(l, harga) || !mounted) return;
      draf = ref.read(listingProvider).run!.listing!;
      setState(() => _harga = null);
    }
    if (!await agen.terbitkan(draf) || !mounted) return;
    tampilkanPesan(context, 'Terbit. ${draf.nama} tampil di katalog');
    context.go('/toko/produk');
    agen.baru();
    ref.read(bahanProvider.notifier).kosongkan();
  }

  Future<void> _ubah() async {
    final perubahan = await bukaLembar<String>(context, judul: 'Apa yang diubah?', isi: (_) => const [_FormUbah()]);
    if (perubahan == null || !mounted) return;
    if (await ref.read(listingProvider.notifier).susunUlangListing(perubahan) && mounted) context.go('/toko/listing');
  }

  Future<void> _tolak(DrafListing l) async {
    if (await ref.read(listingProvider.notifier).tolak(l.id) && mounted) context.go('/toko/listing');
  }

  @override
  Widget build(BuildContext context) {
    final (:run, :mengirim, :galat) = ref.watch(listingProvider);
    final foto = ref.watch(bahanProvider.select((b) => b.foto));
    final l = run?.status == StatusRun.menungguPersetujuan ? run!.listing : null;
    if (l == null) {
      return Halaman(
        judul: 'Periksa draf listing',
        isi: [
          if (!mengirim)
            Keadaan(
              ikon: 'leaf',
              judul: 'Belum ada draf',
              keterangan: 'Foto dan ceritakan barangmu dulu.',
              tombol: 'Buat listing',
              onTap: () => context.go('/toko/listing'),
            ),
        ],
      );
    }

    final kaki = Teks.foot.copyWith(color: context.w.tinta2);
    final harga = _harga ?? l.harga;
    void ubahHarga(int v) => setState(() => _harga = v);
    return Halaman(
      aksi: const TombolPenawaran(),
      judul: 'Periksa draf listing',
      dok: [
        if (galat != null) KotakGalat(galat),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: Tombol('Ubah', gaya: GayaTombol.kedua, kaca: true, onTap: mengirim ? null : _ubah),
            ),
            Expanded(
              child: Tombol('Terbitkan', kaca: true, memuat: mengirim, onTap: () => _terbitkan(l, harga)),
            ),
          ],
        ),
      ],
      isi: [
        if (foto != null) KotakFoto(foto, judul: l.nama, onTap: null),
        Grup(
          anak: [
            Baris(judul: l.nama, keterangan: l.asalUsul),
            Baris(
              judul: 'Jumlah',
              kanan: Text('${angka(l.stok)} kg', style: Teks.isi),
            ),
            Baris(
              judul: 'Penyimpanan',
              keterangan: 'Layak ${l.hariLayak} hari',
              kanan: Text(l.penyimpanan, style: Teks.isi),
            ),
          ],
        ),
        Grup(
          anak: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Harga jual per kg', style: Teks.sub.copyWith(color: context.w.tinta2)),
                            Text(rupiah(harga), style: Teks.t2),
                          ],
                        ),
                      ),
                      PengaturJumlah(
                        nama: 'harga jual',
                        teks: rupiah(_langkah),
                        onKurang: !mengirim && harga - _langkah >= l.min ? () => ubahHarga(harga - _langkah) : null,
                        onTambah: !mengirim && harga + _langkah <= l.maks ? () => ubahHarga(harga + _langkah) : null,
                      ),
                    ],
                  ),
                  GarisAcuan(harga: harga, acuan: l.acuan.harga, besar: true),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 12,
                    children: [
                      Flexible(child: Text(harga == l.saran ? 'Harga saran' : GarisAcuan.banding(harga, l.acuan.harga), style: kaki)),
                      Flexible(child: Text('Acuan ${rupiah(l.acuan.harga)}', style: kaki)),
                    ],
                  ),
                  if (harga > l.acuan.harga)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Pembeli melihat harga ini di atas acuan. Harga saran ${rupiah(l.saran)}.',
                        style: Teks.sub.copyWith(color: context.w.tinta2),
                      ),
                    ),
                ],
              ),
            ),
            // Perkiraan tampilan. Nilai yang dipakai tetap dihitung server.
            Rincian('Perkiraan hasil', rupiah((harga * l.stok).round()), tebal: true),
          ],
        ),
        SumberAcuan.dari(l.acuan),
        const Gerbang(
          setelahSetuju: ['Produk tampil di katalog', 'Pembeli bisa memesan dan menawar'],
          tidakAkan: ['Mengubah harga tanpa izinmu', 'Menerima penawaran sendiri'],
        ),
        Center(child: Tautan('Tolak draf', onTap: mengirim ? null : () => _tolak(l))),
      ],
    );
  }
}

class _FormUbah extends StatefulWidget {
  const _FormUbah();

  @override
  State<_FormUbah> createState() => _FormUbahState();
}

class _FormUbahState extends State<_FormUbah> {
  final _teks = TextEditingController();

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Agen menyusun ulang draf dengan foto yang sama. Untuk harga, ubah langsung di draf.', style: Teks.sub),
      Grup(
        anak: [Kolom(label: 'Perubahan', contoh: 'Contoh: jumlahnya 2 peti', isi: _teks, banyakBaris: true, maks: 500)],
      ),
      const SizedBox(height: 14),
      ValueListenableBuilder(
        valueListenable: _teks,
        builder: (context, isi, _) => Tombol('Susun ulang', onTap: isi.text.trim().length < 3 ? null : () => Navigator.pop(context, isi.text.trim())),
      ),
    ],
  );
}

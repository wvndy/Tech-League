import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../akun/formulir.dart';
import '../belanja/model.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'penjual_ui.dart';

/// Layar 37.
class LayarProdukSaya extends ConsumerWidget {
  const LayarProdukSaya({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Halaman(
    judul: 'Produk',
    akar: true,
    tab: '/toko/produk',
    aksi: const TombolPenawaran(),
    onSegarkan: () => ref.refresh(produkSayaProvider.future).then((_) {}, onError: (_) {}),
    isi: tampilkan(
      ref.watch(produkSayaProvider),
      onCobaLagi: () => ref.invalidate(produkSayaProvider),
      isi: (daftar) => daftar.isEmpty
          ? [
              Keadaan(
                ikon: 'leaf',
                judul: 'Belum ada produk',
                keterangan: 'Foto dan ceritakan barangmu. Agen yang menyusun listingnya.',
                tombol: 'Buat listing',
                onTap: () => context.go('/toko/listing'),
              ),
            ]
          : [
              Grup(
                anak: [
                  for (final p in daftar)
                    Baris(
                      depan: ClipRRect(borderRadius: BorderRadius.circular(15), child: FotoProduk(p, ukuran: 52)),
                      judul: p.nama,
                      keterangan: '${rupiah(p.harga)}/${p.satuan}. ${p.labelLayak}',
                      bawah: p.acuan == null
                          ? Text('Belum ada harga acuan', style: Teks.foot.copyWith(color: context.w.tinta2))
                          : Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: GarisAcuan(harga: p.harga, acuan: p.acuan!.harga),
                            ),
                      kanan: p.stok > 0 ? Text('${angka(p.stok)} ${p.satuan}', style: Teks.hl) : const Label('Habis', gaya: GayaLabel.kuning),
                      onTap: () => _ubah(context, p),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Tombol('Buat listing', ikon: 'plus', onTap: () => context.go('/toko/listing')),
              SumberAcuan(daftar),
            ],
    ),
  );

  Future<void> _ubah(BuildContext context, Produk p) async {
    final pesan = await bukaLembar<String>(context, judul: p.nama, isi: (_) => [_FormStok(p)]);
    if (pesan != null && context.mounted) tampilkanPesan(context, pesan);
  }
}

class _FormStok extends ConsumerStatefulWidget {
  const _FormStok(this.produk);

  final Produk produk;

  @override
  ConsumerState<_FormStok> createState() => _FormStokState();
}

class _FormStokState extends KeadaanFormulir<_FormStok> {
  late final _stok = TextEditingController(text: angka(widget.produk.stok));

  @override
  void dispose() {
    _stok.dispose();
    super.dispose();
  }

  Future<void> _simpan([double? tetap]) async {
    final stok = tetap ?? bacaAngka(_stok.text);
    if (!periksa({'stok': stok == null || stok < 0 || stok > 99999 ? 'Isi angka 0 sampai 99.999' : null})) return;
    await kirim(
      () async {
        await ref.read(aksiTokoProvider).ubahStok(widget.produk, stok!);
        if (mounted) Navigator.pop(context, stok == 0 ? '${widget.produk.nama} ditandai habis' : 'Stok ${widget.produk.nama} diperbarui');
      },
      // Angka di lembar ini sudah usang. Ditutup supaya penjual melihat stok terbaru.
      tangani: (e) {
        if (e.kode != 409) return false;
        Navigator.pop(context, e.pesan);
        return true;
      },
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Stok sekarang ${angka(widget.produk.stok)} ${widget.produk.satuan}. ${widget.produk.labelLayak}.', style: Teks.sub),
      Grup(
        anak: [
          Kolom(
            label: 'Stok baru (${widget.produk.satuan})',
            isi: _stok,
            jenis: const TextInputType.numberWithOptions(decimal: true),
            galat: galat['stok'],
            onSelesai: _simpan,
          ),
        ],
      ),
      if (galatUmum != null) KotakGalat(galatUmum!),
      const SizedBox(height: 14),
      Tombol('Simpan stok', memuat: memuat, onTap: _simpan),
      if (widget.produk.stok > 0) ...[const SizedBox(height: 8), Tombol('Tandai habis', gaya: GayaTombol.kedua, onTap: memuat ? null : () => _simpan(0))],
    ],
  );
}

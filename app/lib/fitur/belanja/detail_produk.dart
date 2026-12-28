import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/halaman.dart';
import '../../komponen/pengatur_jumlah.dart';
import '../../komponen/tombol.dart';
import '../tawar/tawar.dart';
import '../moderasi/laporkan.dart';
import 'data.dart';
import 'model.dart';
import 'produk_ui.dart';

/// Layar 15.
class LayarDetailProduk extends ConsumerStatefulWidget {
  const LayarDetailProduk({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarDetailProduk> createState() => _LayarDetailProdukState();
}

class _LayarDetailProdukState extends ConsumerState<LayarDetailProduk> {
  /// Kosong sampai pengguna mengubahnya, supaya mengikuti isi keranjang.
  double? _jumlah;

  @override
  Widget build(BuildContext context) {
    final sumber = produkProvider(widget.id);
    final data = ref.watch(sumber);
    final p = data.value;
    if (p == null) {
      return Halaman(
        judul: 'Detail produk',
        isi: tampilkan(data, isi: (_) => const [], onCobaLagi: () => ref.invalidate(sumber), tinggi: const [240, 116, 174]),
      );
    }

    final w = context.w;
    final diKeranjang = ref.watch(keranjangProvider.select((k) => k.value?.jumlah(p.id) ?? 0));
    final jumlah = _jumlah ?? (diKeranjang > 0 ? diKeranjang : 1.0);
    final kaki = Teks.foot.copyWith(color: w.tinta2);

    return Halaman(
      judul: p.nama,
      keterangan: p.catatan,
      sampul: FotoProduk(p),
      aksi: const TombolKeranjang(),
      isi: [
        const SizedBox(height: 16),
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
              Flexible(child: Text(_banding(p, acuan), style: kaki)),
              Flexible(child: Text('Acuan ${rupiah(acuan.harga)}', style: kaki)),
            ],
          ),
          const SizedBox(height: 4),
          Text('Sumber acuan: ${acuan.sumber}, ${acuan.tanggal}', style: kaki),
        ] else
          Text('Belum ada harga acuan untuk barang ini', style: kaki),
        Fakta([
          (p.panen, 'Waktu panen atau tangkap'),
          (p.layakSampai, 'Layak sampai'),
          ('${angka(p.stok)} ${p.satuan}', 'Stok penjual'),
          p.rating == null ? ('Baru', 'Belum ada ulasan') : ('${angka(p.rating!)} dari 5', '${ribuan(p.jumlahUlasan)} ulasan'),
        ]),
        Grup(
          anak: [
            Baris(
              inisial: p.penjual.nama,
              judul: p.penjual.nama,
              keterangan: '${p.penjual.peran}, ${p.penjual.lokasi}',
              onTap: () => context.push('/penjual/${p.penjual.id}'),
            ),
            if (p.tersedia && p.stok >= minTawar)
              Baris(ikon: 'tag', judul: 'Ajukan penawaran', keterangan: 'Untuk pembelian $minTawar ${p.satuan} ke atas', onTap: () => bukaTawaran(context, p)),
            if (p.komoditas case final komoditas?)
              Baris(ikon: 'chart', judul: 'Riwayat harga', onTap: () => context.push(Uri(path: '/harga', queryParameters: {'komoditas': komoditas}).toString())),
          ],
        ),
        Align(alignment: Alignment.centerLeft, child: Tautan('Laporkan listing', onTap: () => laporkanKonten(context, ref, 'produk', p.id))),
      ],
      dok: [
        if (!p.tersedia)
          const Tombol('Barang tidak tersedia', kaca: true, onTap: null)
        else
          Row(
            spacing: 8,
            children: [
              PengaturJumlah(
                kaca: true,
                nama: p.nama,
                teks: '${angka(jumlah)} ${p.satuan}',
                onKurang: jumlah > 1 ? () => setState(() => _jumlah = jumlah - 1) : null,
                onTambah: jumlah + 1 > p.stok ? null : () => setState(() => _jumlah = jumlah + 1),
              ),
              Expanded(
                child: Tombol(
                  // Perkiraan tampilan. Total yang dipakai tetap dihitung server.
                  diKeranjang > 0 ? 'Ubah jumlah' : 'Tambah ${rupiah((p.harga * jumlah).round())}',
                  kaca: true,
                  onTap: diKeranjang == jumlah
                      ? null
                      : () => ubahKeranjang(context, ref, p, jumlah, pesan: '${p.nama} ${angka(jumlah)} ${p.satuan} di keranjang'),
                ),
              ),
            ],
          ),
      ],
    );
  }

  String _banding(Produk p, Acuan acuan) {
    final selisih = acuan.harga - p.harga;
    if (selisih == 0) return 'Sama dengan acuan';
    return selisih > 0 ? 'Hemat ${rupiah(selisih)}/${p.satuan}' : 'Lebih mahal ${rupiah(-selisih)}/${p.satuan}';
  }
}

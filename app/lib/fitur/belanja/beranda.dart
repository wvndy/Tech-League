import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/tombol.dart';
import '../pesanan/data.dart';
import '../pesanan/model.dart';
import 'data.dart';
import 'model.dart';
import 'produk_ui.dart';

const _hemat = (cari: '', kategori: null, ratingTinggi: false, urut: 'hemat');
const _ikan = (cari: '', kategori: 'ikan', ratingTinggi: false, urut: 'baru');

/// Layar 13.
class LayarBeranda extends ConsumerWidget {
  const LayarBeranda({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hemat = ref.watch(katalogProvider(_hemat));
    final ikan = ref.watch(katalogProvider(_ikan));
    void muatUlang() {
      ref
        ..invalidate(katalogProvider(_hemat))
        ..invalidate(katalogProvider(_ikan))
        ..invalidate(alamatProvider)
        ..invalidate(daftarPesananProvider)
        ..invalidate(keranjangProvider);
    }

    return Halaman(
      judul: 'Butuh apa\nhari ini?',
      akar: true,
      tab: '/beranda',
      bilah: BilahKeranjang.untuk(ref),
      aksi: const TombolKeranjang(),
      onSegarkan: () async {
        muatUlang();
        await ref.read(katalogProvider(_hemat).future).then((_) {}, onError: (_) {});
      },
      isi: [
        const _AlamatUtama(),
        const _TulisKebutuhan(),
        const _PesananBerjalan(),
        if (hemat.hasValue && ikan.hasValue && hemat.requireValue.isEmpty)
          const Keadaan(ikon: 'leaf', judul: 'Belum ada barang hari ini', keterangan: 'Penjual biasanya mengisi stok pagi hari.')
        else
          // Satu keadaan untuk kedua rak, supaya tidak ada dua pesan gagal.
          ...tampilkan(
            hemat.hasValue ? ikan : hemat,
            onCobaLagi: muatUlang,
            tinggi: const [230, 230],
            isi: (baruMendarat) {
              final murah = [
                for (final p in hemat.value ?? const [])
                  if (p.acuan != null && p.harga < p.acuan!.harga) p,
              ].take(6).toList();
              return [
                if (murah.isNotEmpty) ...[
                  JudulBagian('Di bawah acuan hari ini', tautan: 'Semua', onTap: () => context.go('/katalog')),
                  RakProduk([...murah]),
                ],
                if (baruMendarat.isNotEmpty) ...[
                  JudulBagian('Baru mendarat', tautan: 'Semua', onTap: () => context.go('/katalog?kategori=ikan')),
                  RakProduk(baruMendarat.take(6).toList()),
                ],
                SumberAcuan(hemat.value ?? const []),
              ];
            },
          ),
      ],
    );
  }
}

/// Pintu masuk ke JALA AI.
class _TulisKebutuhan extends StatelessWidget {
  const _TulisKebutuhan();

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final redup = Teks.foot.copyWith(color: w.tinta2);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Tekan(
        onTap: () => context.go('/ai?tulis'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            color: w.permukaan,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: w.utama, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 46),
                child: Text('“20 kg kakap dan 10 kg cabai rawit untuk Jumat”', style: Teks.isi.copyWith(color: w.tinta2)),
              ),
              Row(
                spacing: 12,
                children: [
                  Expanded(child: Text('Agen menyusun, kamu menyetujui', style: redup)),
                  Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: w.utama, borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      spacing: 6,
                      children: [
                        Ikon('spark', ukuran: 18, warna: w.diUtama),
                        Text(
                          'Tulis',
                          style: Teks.sub.copyWith(color: w.diUtama, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pesanan berjalan yang terbaru. Tidak tampil jika tidak ada.
class _PesananBerjalan extends ConsumerWidget {
  const _PesananBerjalan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(daftarPesananProvider('berjalan')).value?.firstOrNull;
    if (p == null) return const SizedBox.shrink();
    return Grup(
      anak: [
        Baris(
          ikon: 'truck',
          judul: switch (p.status) {
            StatusPesanan.menungguPembayaran => 'Bayar sebelum ${p.bayarSebelum}',
            StatusPesanan.tiba => 'Pesanan sudah tiba',
            _ => '${p.label}. Tiba ${pisahWaktu(p.tiba).$1}',
          },
          keterangan: p.namaBarang,
          bawah: p.status == StatusPesanan.menungguPembayaran
              ? null
              : _Kemajuan((p.status.index - StatusPesanan.dibayar.index + 1) / 5),
          onTap: () => context.push('/pesanan/${p.id}'),
        ),
      ],
    );
  }
}

/// Seberapa jauh pesanan sudah berjalan dari lima tahapnya.
class _Kemajuan extends StatelessWidget {
  const _Kemajuan(this.bagian);

  final double bagian;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(value: bagian.clamp(0, 1), minHeight: 8, backgroundColor: context.w.isian2, color: context.w.utama),
    ),
  );
}

class _AlamatUtama extends ConsumerWidget {
  const _AlamatUtama();

  /// Nama alamat dan kawasannya, misalnya "Warung Apip, Batam Center".
  static String _ringkas(Alamat a) {
    final bagian = a.alamat.split(', ');
    return bagian.length < 3 ? a.nama : '${a.nama}, ${bagian[bagian.length - 2]}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(alamatProvider).value;
    final utama = daftar?.where((a) => a.utama).firstOrNull;
    final warna = context.w.utamaTinta;
    return Align(
      alignment: Alignment.centerLeft,
      child: Tekan(
        onTap: () => context.push('/alamat'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Ikon('pin', ukuran: 17, warna: warna),
              Flexible(
                child: Text(
                  utama != null ? _ringkas(utama) : (daftar != null && daftar.isEmpty ? 'Tambah alamat' : 'Alamat'),
                  style: Teks.sub.copyWith(color: warna, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/tombol.dart';
import 'data.dart';
import 'produk_ui.dart';

const _hemat = (cari: '', kategori: null, ratingTinggi: false, urut: 'hemat');
const _ikan = (cari: '', kategori: 'ikan', ratingTinggi: false, urut: 'baru');

/// Layar 13. Kartu JALA AI dan pesanan berjalan menyusul di langkahnya.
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
        ..invalidate(keranjangProvider);
    }

    return Halaman(
      judul: 'Butuh apa\nhari ini?',
      akar: true,
      tab: '/beranda',
      aksi: const TombolKeranjang(),
      onSegarkan: () async {
        muatUlang();
        await ref.read(katalogProvider(_hemat).future).then((_) {}, onError: (_) {});
      },
      isi: [
        const _AlamatUtama(),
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

class _AlamatUtama extends ConsumerWidget {
  const _AlamatUtama();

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
                  utama?.nama ?? (daftar != null && daftar.isEmpty ? 'Tambah alamat' : 'Alamat'),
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

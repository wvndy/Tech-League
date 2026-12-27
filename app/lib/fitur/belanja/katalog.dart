import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import 'data.dart';
import 'produk_ui.dart';

const _urutan = {'hemat': 'Paling hemat dari acuan', 'murah': 'Harga terendah', 'laris': 'Paling laris'};
const _saring = {'semua': 'Semua', 'ikan': 'Ikan', 'sayur': 'Sayur', 'pokok': 'Pokok', 'rating': 'Rating 4,8 ke atas'};

/// Layar 14.
class LayarKatalog extends ConsumerStatefulWidget {
  const LayarKatalog({super.key, this.kategori});

  final String? kategori;

  @override
  ConsumerState<LayarKatalog> createState() => _LayarKatalogState();
}

class _LayarKatalogState extends ConsumerState<LayarKatalog> {
  final _isian = TextEditingController();
  late String _pilih = _saring.containsKey(widget.kategori) ? widget.kategori! : 'semua';
  String _cari = '', _urut = 'hemat';
  Timer? _tunda;

  Saringan get _saringan =>
      (cari: _cari, kategori: const {'ikan', 'sayur', 'pokok'}.contains(_pilih) ? _pilih : null, ratingTinggi: _pilih == 'rating', urut: _urut);

  @override
  void dispose() {
    _tunda?.cancel();
    _isian.dispose();
    super.dispose();
  }

  /// Menunggu pengguna berhenti mengetik, supaya tidak ada permintaan per huruf.
  void _ketik(String teks) {
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 350), () => setState(() => _cari = teks.trim()));
  }

  void _bersihkan() {
    _tunda?.cancel();
    _isian.clear();
    setState(() {
      _cari = '';
      _pilih = 'semua';
    });
  }

  Future<void> _pilihUrutan() async {
    final hasil = await bukaLembar<String>(
      context,
      judul: 'Urutkan',
      isi: (context) => [for (final u in _urutan.entries) Pilihan(judul: u.value, terpilih: u.key == _urut, onTap: () => Navigator.pop(context, u.key))],
    );
    if (hasil != null && mounted) setState(() => _urut = hasil);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final sumber = katalogProvider(_saringan);
    return Halaman(
      judul: 'Katalog',
      akar: true,
      tab: '/katalog',
      aksi: const TombolKeranjang(),
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      isi: [
        Container(
          height: 48,
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: w.isian, borderRadius: BorderRadius.circular(24)),
          child: Row(
            spacing: 10,
            children: [
              Ikon('search', warna: w.tinta2),
              Expanded(
                child: Semantics(
                  label: 'Cari produk',
                  child: TextField(
                    controller: _isian,
                    onChanged: _ketik,
                    maxLength: 60,
                    textInputAction: TextInputAction.search,
                    style: Teks.isi.copyWith(color: w.tinta),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      counterText: '',
                      hintText: 'Ikan, cabai, atau penjual',
                      hintStyle: Teks.isi.copyWith(color: w.tinta2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            spacing: 8,
            children: [
              for (final s in _saring.entries)
                Tekan(
                  terpilih: s.key == _pilih,
                  onTap: () => setState(() => _pilih = s.key),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s.key == _pilih ? w.navy : w.permukaan,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: s.key == _pilih ? w.navy : w.garis),
                    ),
                    child: Text(
                      s.value,
                      style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: s.key == _pilih ? w.diNavy : w.tinta),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Tekan(
            label: 'Urutkan: ${_urutan[_urut]}',
            onTap: _pilihUrutan,
            child: ExcludeSemantics(
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Ikon('sort', warna: w.utamaTinta),
                    Flexible(
                      child: Text(
                        _urutan[_urut]!,
                        style: Teks.sub.copyWith(color: w.utamaTinta, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ...tampilkan(
          ref.watch(sumber),
          onCobaLagi: () => ref.invalidate(sumber),
          tinggi: const [280, 280],
          isi: (produk) => produk.isEmpty
              ? [
                  Keadaan(
                    ikon: 'search',
                    judul: _cari.isEmpty ? 'Belum ada barang di sini' : 'Tidak ada “$_cari”',
                    keterangan: 'Coba nama lain atau tampilkan semua barang.',
                    tombol: 'Tampilkan semua',
                    onTap: _bersihkan,
                  ),
                ]
              : [KisiProduk(produk), SumberAcuan(produk)],
        ),
      ],
    );
  }
}

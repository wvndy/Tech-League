import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';

const _label = ['Segar', 'Harga sesuai', 'Cepat sampai', 'Kemasan rapi'];

/// Layar 24. Satu ulasan untuk satu barang yang sudah diterima.
class LayarUlasan extends ConsumerStatefulWidget {
  const LayarUlasan({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarUlasan> createState() => _LayarUlasanState();
}

class _LayarUlasanState extends ConsumerState<LayarUlasan> {
  final _isi = TextEditingController();
  final _pilih = <String>{};
  int _bintang = 0;
  int? _barang;
  bool _mengirim = false;

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  Future<void> _kirim(ItemPesanan barang, bool terakhir) async {
    setState(() => _mengirim = true);
    try {
      await ref.read(apiProvider).kirim('/pesanan/${widget.id}/ulasan', {
        'item_id': barang.id,
        'bintang': _bintang,
        'label': _pilih.toList(),
        'isi': _isi.text.trim(),
      });
      ref
        ..invalidate(pesananProvider(widget.id))
        ..invalidate(daftarPesananProvider);
      if (!mounted) return;
      tampilkanPesan(context, 'Ulasan terkirim');
      // Barang lain di pesanan yang sama diulas berikutnya.
      if (terakhir) {
        context.go('/pesanan/${widget.id}');
      } else {
        setState(() {
          _bintang = 0;
          _barang = null;
          _pilih.clear();
          _isi.clear();
          _mengirim = false;
        });
      }
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      tampilkanPesan(context, e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final sumber = pesananProvider(widget.id);
    final data = ref.watch(sumber);
    final belum = [for (final i in data.value?.item ?? const <ItemPesanan>[]) if (i.id != null && i.bintang == null) i];
    final barang = belum.where((i) => i.id == _barang).firstOrNull ?? belum.firstOrNull;
    return Halaman(
      judul: 'Bagaimana belanjamu?',
      keterangan: barang == null ? null : '${barang.nama} dari ${barang.penjual}',
      aksi: const TombolKeranjang(),
      dok: [
        if (barang != null)
          Tombol(
            _bintang == 0 ? 'Pilih bintang dulu' : 'Kirim ulasan',
            kaca: true,
            memuat: _mengirim,
            onTap: _bintang == 0 ? null : () => _kirim(barang, belum.length == 1),
          ),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(sumber),
        tinggi: const [64, 116],
        isi: (p) => barang == null
            ? const [Keadaan(ikon: 'star', judul: 'Sudah diulas', keterangan: 'Semua barang di pesanan ini sudah kamu beri bintang.')]
            : [
                if (belum.length > 1)
                  Keping<int>(
                    pilihan: {for (final i in belum) i.id!: i.nama},
                    terpilih: barang.id!,
                    onPilih: (v) => setState(() => _barang = v),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 22, bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var k = 1; k <= 5; k++)
                        Tekan(
                          label: '$k bintang',
                          terpilih: k <= _bintang,
                          onTap: () => setState(() => _bintang = k),
                          child: SizedBox.square(
                            dimension: 48,
                            child: Center(child: Ikon('star', ukuran: 34, isi: k <= _bintang, warna: k <= _bintang ? w.kuning : w.isian2)),
                          ),
                        ),
                    ],
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final l in _label)
                      Tekan(
                        terpilih: _pilih.contains(l),
                        onTap: () => setState(() => _pilih.contains(l) ? _pilih.remove(l) : _pilih.add(l)),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: _pilih.contains(l) ? w.navy : w.permukaan,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: _pilih.contains(l) ? w.navy : w.garis),
                          ),
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: Text(l, style: Teks.sub.copyWith(fontWeight: FontWeight.w600, color: _pilih.contains(l) ? w.diNavy : w.tinta)),
                          ),
                        ),
                      ),
                  ],
                ),
                Grup(anak: [Kolom(label: 'Ceritakan, opsional', isi: _isi, contoh: 'Kondisi barang, ukuran, atau pelayanan', banyakBaris: true, maks: 500)]),
              ],
      ),
    );
  }
}

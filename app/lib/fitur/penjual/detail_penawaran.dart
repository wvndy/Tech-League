import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/garis_acuan.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/pengatur_jumlah.dart';
import '../../komponen/tombol.dart';
import '../agen/data.dart';
import '../belanja/model.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'penawaran.dart';
import 'penjual_ui.dart';

/// Layar 39. Mengubah satu rekomendasi agen, atau menjawab langsung tanpa agen.
class LayarDetailPenawaran extends ConsumerStatefulWidget {
  const LayarDetailPenawaran({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarDetailPenawaran> createState() => _LayarDetailPenawaranState();
}

class _LayarDetailPenawaranState extends ConsumerState<LayarDetailPenawaran> {
  static const _langkah = 500;

  /// Kosong sampai penjual mengubahnya, supaya mengikuti rekomendasi agen.
  String? _keputusan;
  int? _balik;
  bool _mengirim = false;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(tawaranMasukProvider);
    final t = data.value?.where((d) => d.daftar.any((o) => o.id == widget.id)).firstOrNull;
    if (t == null) {
      return Halaman(
        judul: 'Penawaran',
        isi: tampilkan(
          data,
          onCobaLagi: () => ref.invalidate(tawaranMasukProvider),
          isi: (_) => const [Keadaan(ikon: 'tag', judul: 'Penawaran tidak ada lagi', keterangan: 'Pembeli mungkin sudah membatalkannya.')],
        ),
      );
    }
    final p = t.produk;
    final o = t.daftar.firstWhere((o) => o.id == widget.id);
    final agen = ref.watch(agenProvider);
    final rekom = rekomendasiUntuk(agen.run, p.id);
    final saran = rekom?.item[o.id];
    final menunggu = o.status == 'menunggu';

    final bisaBalik = o.harga < p.harga;
    final keputusan = _keputusan ?? saran?.keputusan ?? 'terima';
    final tengah = ((o.harga + p.harga) / 2 / _langkah).round() * _langkah;
    final balik = _balik ?? saran?.hargaBalik ?? (tengah > o.harga && tengah <= p.harga ? tengah : p.harga);
    final harga = keputusan == 'balik' ? balik : o.harga;

    Future<void> simpan() async {
      final hargaBalik = keputusan == 'balik' ? balik : null;
      setState(() => _mengirim = true);
      try {
        if (rekom != null) {
          final berhasil = await ref.read(agenProvider.notifier).ubahJawaban(rekom, o.id, keputusan, hargaBalik);
          if (!berhasil) return;
        } else {
          await ref.read(aksiTokoProvider).jawab(o.id, keputusan, hargaBalik);
        }
        if (!context.mounted) return;
        tampilkanPesan(context, rekom != null ? 'Rekomendasi diubah, belum terkirim' : 'Jawaban terkirim ke ${o.pembeli}');
        Navigator.pop(context);
      } on GalatApi catch (e) {
        if (context.mounted) tampilkanPesan(context, e.pesan);
      } finally {
        if (mounted) setState(() => _mengirim = false);
      }
    }

    return Halaman(
      aksi: const TombolPenawaran(),
      judul: o.pembeli,
      keterangan: '${o.kaliBelanja} kali belanja${o.rating == null ? '' : ', rating ${angka(o.rating!)}'}',
      dok: [if (menunggu) Tombol(rekom != null ? 'Simpan ke rekomendasi' : 'Kirim jawaban ini', kaca: true, memuat: _mengirim, onTap: simpan)],
      isi: [
        Fakta([('${angka(o.jumlah)} ${p.satuan}', p.nama), (rupiah(o.harga), 'Tawaran per ${p.satuan}')]),
        const SizedBox(height: 8),
        if (p.acuan case final acuan?)
          ..._garis(o.harga, acuan, GarisAcuan.banding(o.harga, acuan.harga))
        else
          const Text('Belum ada harga acuan', style: Teks.foot),
        if (saran?.alasan case final alasan?) Petunjuk('spark', alasan),
        const SizedBox(height: 26),
        Semantics(header: true, child: const Text('Jawabanmu', style: Teks.t3)),
        if (!menunggu)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Align(alignment: Alignment.centerLeft, child: labelTawaran(o, null)),
          )
        else ...[
          Segmen(
            pilihan: {'terima': 'Terima', if (bisaBalik) 'balik': 'Tawar balik', 'tolak': 'Tolak'},
            terpilih: keputusan,
            onPilih: (v) => setState(() => _keputusan = v),
          ),
          if (keputusan == 'balik')
            Grup(
              anak: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(rupiah(balik), style: Teks.t2)),
                          PengaturJumlah(
                            nama: 'harga tawar balik',
                            teks: rupiah(_langkah),
                            onKurang: balik - _langkah > o.harga ? () => setState(() => _balik = balik - _langkah) : null,
                            onTambah: balik < p.harga ? () => setState(() => _balik = (balik + _langkah).clamp(0, p.harga)) : null,
                          ),
                        ],
                      ),
                      if (p.acuan case final acuan?) ..._garis(balik, acuan, 'Harga tawar balik'),
                    ],
                  ),
                ),
              ],
            ),
          Grup(
            anak: [
              Rincian('Harga listingmu', '${rupiah(p.harga)}/${p.satuan}'),
              // Perkiraan tampilan. Nilai yang dipakai tetap dihitung server.
              Rincian('Nilai transaksi', rupiah(keputusan == 'tolak' ? 0 : (harga * o.jumlah).round()), tebal: true),
            ],
          ),
          if (agen.galat != null && rekom != null) KotakGalat(agen.galat!),
        ],
        SumberAcuan([p]),
        if (!menunggu && o.status == 'balik') Petunjuk('clock', 'Menunggu pembeli menjawab. Harga ini berlaku 48 jam.'),
      ],
    );
  }

  List<Widget> _garis(int harga, Acuan acuan, String kiri) {
    final kaki = Teks.foot.copyWith(color: context.w.tinta2);
    return [
      GarisAcuan(harga: harga, acuan: acuan.harga, besar: true),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 12,
        children: [
          Flexible(child: Text(kiri, style: kaki)),
          Flexible(child: Text('Acuan ${rupiah(acuan.harga)}', style: kaki)),
        ],
      ),
    ];
  }
}

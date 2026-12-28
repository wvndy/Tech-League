import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/kolom.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tahap.dart';
import '../../komponen/tombol.dart';
import '../akun/formulir.dart';
import '../belanja/produk_ui.dart';
import 'data.dart';
import 'model.dart';
import 'penjual_ui.dart';

/// Layar 41.
class LayarKirimResi extends ConsumerStatefulWidget {
  const LayarKirimResi({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarKirimResi> createState() => _LayarKirimResiState();
}

class _LayarKirimResiState extends KeadaanFormulir<LayarKirimResi> {
  final _resi = TextEditingController();

  @override
  void dispose() {
    _resi.dispose();
    super.dispose();
  }

  Future<void> _simpan(Kiriman k) async {
    final resi = _resi.text.trim();
    if (!periksa({'resi': RegExp(r'^[A-Za-z0-9-]{8,40}$').hasMatch(resi) ? null : 'Nomor resi minimal 8 karakter, huruf dan angka saja'})) return;
    await kirim(() async {
      await ref.read(aksiTokoProvider).kirim(k, resi);
      if (mounted) tampilkanPesan(context, 'Pembeli bisa melihat resinya sekarang');
    });
  }

  @override
  Widget build(BuildContext context) {
    final sumber = kirimanProvider(widget.id);
    final data = ref.watch(sumber);
    final k = data.value;
    final perlu = k?.perluDikirim ?? false;
    return Halaman(
      aksi: const TombolPenawaran(),
      judul: k == null ? 'Kirim pesanan' : 'Kirim ke ${k.pembeli}',
      keterangan: k?.kode,
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      dok: [if (perlu) Tombol('Tandai sudah dikirim', kaca: true, memuat: memuat, onTap: () => _simpan(k!))],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(sumber),
        tinggi: const [76, 200, 70],
        isi: (k) => [
          Grup(
            anak: [
              for (final i in k.item)
                Baris(
                  depan: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: FotoProduk.dari(foto: i.foto, kategori: i.kategori, ukuran: 52),
                  ),
                  judul: i.nama,
                  keterangan: '${angka(i.jumlah)} ${i.satuan}',
                  kanan: Text(rupiah(i.subtotal), style: Teks.hl),
                ),
              Baris(ikon: 'truck', judul: k.kurir, keterangan: k.kirim),
            ],
          ),
          GarisTahap([
            ('Dibayar pembeli', 'Dana simulasi ditahan di escrow, ${k.dibayarPada}'),
            ('Kemas dan isi resi', k.resi == null ? 'Menunggu kamu kirim' : 'Resi ${k.resi}, ${k.dikirimPada}'),
            ('Diterima pembeli', k.selesai ? 'Dana simulasi sudah cair' : 'Dana simulasi cair setelah pembeli konfirmasi'),
          ], kini: k.selesai ? 3 : (k.perluDikirim ? 1 : 2)),
          if (k.perluDikirim)
            Grup(
              anak: [Kolom(label: 'Nomor resi', isi: _resi, contoh: 'Contoh JNK-88120994', galat: galat['resi'], onSelesai: () => _simpan(k))],
            ),
          if (galatUmum != null) KotakGalat(galatUmum!),
        ],
      ),
    );
  }
}

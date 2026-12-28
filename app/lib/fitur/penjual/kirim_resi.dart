import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/format.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tahap.dart';
import '../../komponen/tombol.dart';
import '../akun/formulir.dart';
import '../belanja/produk_ui.dart';
import '../chat/chat.dart';
import 'data.dart';
import 'model.dart';
import 'penjual_ui.dart';

/// Layar 41. Penjual mengantar sendiri, jadi tidak ada nomor resi.
class LayarKirimResi extends ConsumerStatefulWidget {
  const LayarKirimResi({super.key, required this.id});

  final int id;

  @override
  ConsumerState<LayarKirimResi> createState() => _LayarKirimResiState();
}

class _LayarKirimResiState extends KeadaanFormulir<LayarKirimResi> {
  Future<void> _berangkat(Kiriman k) => kirim(() async {
    await ref.read(aksiTokoProvider).berangkat(k);
    if (mounted) tampilkanPesan(context, 'Pembeli bisa melihat kamu sedang mengantar');
  });

  /// Ditanya dulu: tombolnya menempati tempat yang sama dengan "Berangkat antar", dan tidak bisa dibatalkan.
  Future<void> _sampai(Kiriman k) async {
    final yakin = await bukaLembar<bool>(
      context,
      judul: 'Sudah diserahkan?',
      isi: (context) => [
        Text('Barang untuk ${k.pembeli} sudah diterima di alamatnya.', style: Teks.sub.copyWith(color: context.w.tinta2)),
        const SizedBox(height: 14),
        Tombol('Ya, sudah sampai', onTap: () => Navigator.pop(context, true)),
      ],
    );
    if (yakin != true) return;
    await kirim(() => ref.read(aksiTokoProvider).sampai(k));
  }

  Future<void> _salin(String alamat) async {
    await Clipboard.setData(ClipboardData(text: alamat));
    if (mounted) tampilkanPesan(context, 'Alamat disalin');
  }

  @override
  Widget build(BuildContext context) {
    final sumber = kirimanProvider(widget.id);
    final data = ref.watch(sumber);
    final k = data.value;
    return Halaman(
      aksi: const TombolPenawaran(),
      judul: k == null ? 'Antar pesanan' : 'Antar ke ${k.pembeli}',
      keterangan: k?.kode,
      onSegarkan: () => ref.refresh(sumber.future).then((_) {}, onError: (_) {}),
      dok: [
        if (k?.perluBerangkat ?? false) Tombol('Berangkat antar', kaca: true, memuat: memuat, onTap: () => _berangkat(k!)),
        if (k?.diJalan ?? false) Tombol('Sudah sampai', kaca: true, memuat: memuat, onTap: () => _sampai(k!)),
      ],
      isi: tampilkan(
        data,
        onCobaLagi: () => ref.invalidate(sumber),
        tinggi: const [76, 76, 200],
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
            ],
          ),
          if (k.alamat case final alamat?)
            Grup(
              anak: [
                Baris(
                  ikon: 'pin',
                  judul: 'Alamat antar',
                  keterangan: alamat,
                  panah: false,
                  kanan: Text(
                    'Salin',
                    style: Teks.sub.copyWith(color: context.w.utamaTinta, fontWeight: FontWeight.w600),
                  ),
                  onTap: () => _salin(alamat),
                ),
              ],
            ),
          if (k.pesananId case final pesanan?)
            Grup(anak: [Baris(ikon: 'chat', judul: 'Chat pembeli', onTap: () => bukaChat(context, ref, {'pesanan_id': pesanan}))]),
          GarisTahap([
            ('Dibayar pembeli', 'Dana simulasi ditahan di escrow, ${k.dibayarPada}'),
            (
              'Antar sendiri',
              k.tibaPada != null
                  ? 'Sampai ${k.tibaPada}'
                  : k.dikirimPada != null
                  ? 'Berangkat ${k.dikirimPada}'
                  : k.kirim,
            ),
            ('Diterima pembeli', k.selesai ? 'Dana simulasi sudah cair' : 'Dana simulasi cair setelah pembeli konfirmasi'),
          ], kini: k.selesai ? 3 : (k.tibaPada != null ? 2 : 1)),
          if (galatUmum != null) KotakGalat(galatUmum!),
        ],
      ),
    );
  }
}

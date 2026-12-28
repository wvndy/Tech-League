import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../komponen/daftar.dart';
import '../../komponen/lembar.dart';

/// Harus sama dengan LaporanKonten::ALASAN di server.
const _alasan = {
  'produk': ['Foto tidak sesuai produk', 'Klaim tanpa bukti', 'Harga menyesatkan'],
  'ulasan': ['Mengajak transaksi di luar JALA', 'Ulasan palsu', 'Kata-kata kasar'],
  'chat': ['Mengajak bayar di luar JALA', 'Tautan mencurigakan', 'Kata-kata kasar'],
};

/// Pengguna memilih alasan, lalu laporannya masuk antrean moderasi admin.
Future<void> laporkanKonten(BuildContext context, WidgetRef ref, String jenis, int id) async {
  final api = ref.read(apiProvider);
  final pilih = await bukaLembar<String>(
    context,
    judul: 'Laporkan ke admin',
    isi: (lembar) => [
      Grup(anak: [for (final a in _alasan[jenis]!) Baris(judul: a, onTap: () => Navigator.pop(lembar, a))]),
    ],
  );
  if (pilih == null) return;
  String pesan;
  try {
    pesan = (await api.kirim('/lapor-konten', {'jenis': jenis, 'id': id, 'alasan': pilih}))['pesan'] as String;
  } on GalatApi catch (e) {
    pesan = e.pesan;
  }
  if (context.mounted) tampilkanPesan(context, pesan);
}

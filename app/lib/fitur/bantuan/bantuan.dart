import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/ikon.dart';
import '../../komponen/lembar.dart';
import '../chat/chat.dart';
import '../notifikasi/kepala_peran.dart';

/// Jawaban hanya menyebut hal yang benar-benar dilakukan aplikasi.
const _tanya = [
  (
    'Kapan dana sampai ke penjual?',
    'Setelah pembeli mengonfirmasi barang diterima. Pembayaran di JALA saat ini masih simulasi.',
  ),
  (
    'Barang tiba tidak segar',
    'Jangan konfirmasi dulu. Buka pesanannya, tekan "Ada masalah dengan barang", lalu kirim foto dan ceritanya. Dana ditahan sampai admin memutuskan.',
  ),
  (
    'Dari mana harga acuan?',
    'Panel Harga Badan Pangan Nasional, diambil server tiap pukul 08.00 dan 14.00. Penjual dan admin tidak bisa mengubahnya.',
  ),
  (
    'Apakah agen bisa membayar sendiri?',
    'Tidak. Agen hanya menyusun draf. Pembayaran dan penerbitan selalu menunggu persetujuanmu.',
  ),
];

/// Layar 11.
class LayarBantuan extends ConsumerStatefulWidget {
  const LayarBantuan({super.key});

  @override
  ConsumerState<LayarBantuan> createState() => _LayarBantuanState();
}

class _LayarBantuanState extends ConsumerState<LayarBantuan> {
  final _cari = TextEditingController();

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _jawab(String judul, String isi) => bukaLembar<void>(
    context,
    judul: judul,
    isi: (context) => [Text(isi, style: Teks.isi.copyWith(color: context.w.tinta2))],
  );

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final peran = ref.watch(sesiProvider)?.peran;
    final kata = _cari.text.trim().toLowerCase();
    final cocok = [
      for (final (tanya, jawab) in _tanya)
        if (tanya.toLowerCase().contains(kata) || jawab.toLowerCase().contains(kata)) (tanya, jawab),
    ];
    return Halaman(
      judul: 'Bantuan',
      aksi: const KepalaPeran(),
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
                  label: 'Cari bantuan',
                  child: TextField(
                    controller: _cari,
                    onChanged: (_) => setState(() {}),
                    maxLength: 60,
                    style: Teks.isi.copyWith(color: w.tinta),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      counterText: '',
                      hintText: 'Cari bantuan',
                      hintStyle: Teks.isi.copyWith(color: w.tinta2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (cocok.isNotEmpty) Grup(anak: [for (final (tanya, jawab) in cocok) Baris(judul: tanya, onTap: () => _jawab(tanya, jawab))]),
        if (cocok.isEmpty) const Petunjuk('search', 'Belum ada jawaban untuk kata itu. Tanyakan ke admin.'),
        Grup(
          anak: [
            if (peran == Peran.pembeli) Baris(ikon: 'spark', judul: 'Tanya JALA AI', onTap: () => context.go('/ai')),
            Baris(ikon: 'chat', judul: 'Hubungi admin', keterangan: 'Chat langsung dengan admin', onTap: () => bukaChat(context, ref, {'admin': true})),
          ],
        ),
      ],
    );
  }
}

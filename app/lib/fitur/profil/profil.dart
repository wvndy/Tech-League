import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';

/// Diambil ulang setiap kali sesi berganti.
final profilProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  // Setelah keluar tidak ada yang perlu diambil. Router segera menutup layar ini.
  if (ref.watch(sesiProvider) == null) return Completer<Map<String, dynamic>>().future;
  return (await ref.read(apiProvider).ambil('/saya'))['user'] as Map<String, dynamic>;
});

/// Dua huruf untuk avatar. "H. Bahar" menjadi HB, "Koperasi Tani Makmur" menjadi TM.
String inisial(String nama) {
  final kata = nama.split(RegExp(r'[\s.]+')).where((k) => k.isNotEmpty).toList();
  final dua = kata.length > 2 ? kata.sublist(kata.length - 2) : kata;
  return dua.map((k) => k[0].toUpperCase()).join();
}

/// Layar 07. Baris untuk layar yang belum jadi ditambahkan di langkahnya.
class LayarProfil extends ConsumerWidget {
  const LayarProfil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider);
    return Halaman(
      judul: 'Profil',
      akar: true,
      onSegarkan: () => ref.refresh(profilProvider.future).then((_) {}, onError: (_) {}),
      isi: [
        ...switch (profil) {
          AsyncValue(:final value?) => [
            _Kepala(value),
            Grup(
              anak: [
                Baris(ikon: 'user', judul: 'Data diri', onTap: () => _dataDiri(context, value)),
                Baris(ikon: 'gear', judul: 'Pengaturan', onTap: () => context.go('/profil/pengaturan')),
              ],
            ),
          ],
          AsyncValue(:final error?) => [
            Keadaan.gagal(error is GalatApi ? error.pesan : 'Terjadi kesalahan di aplikasi.', onCobaLagi: () => ref.invalidate(profilProvider)),
          ],
          _ => [
            const Memuat(tinggi: [64, 116]),
          ],
        },
        Grup(
          anak: [
            Baris(ikon: 'refresh', judul: 'Ganti peran', onTap: () => _keluar(context, ref, gantiPeran: true)),
            Baris(ikon: 'back', judul: 'Keluar', onTap: () => _keluar(context, ref)),
          ],
        ),
      ],
    );
  }

  void _dataDiri(BuildContext context, Map<String, dynamic> user) => bukaLembar<void>(
    context,
    judul: 'Data diri',
    isi: (_) => [
      Grup(
        anak: [
          for (final (label, isi) in [('Nama', user['nama']), ('WhatsApp', user['no_hp']), ('Email', user['email'])]) Baris(judul: '$isi', keterangan: label),
        ],
      ),
    ],
  );

  Future<void> _keluar(BuildContext context, WidgetRef ref, {bool gantiPeran = false}) async {
    final router = GoRouter.of(context);
    final sesi = ref.read(sesiProvider.notifier);
    final yakin = await bukaLembar<bool>(
      context,
      judul: gantiPeran ? 'Ganti peran?' : 'Keluar dari JALA?',
      isi: (context) => [
        Text(
          gantiPeran ? 'Satu akun untuk satu peran. Kamu akan keluar, lalu masuk dengan akun peran lain.' : 'Datamu tetap tersimpan di akun.',
          style: Teks.sub.copyWith(color: context.w.tinta2),
        ),
        const SizedBox(height: 14),
        Tombol(gantiPeran ? 'Lanjut' : 'Keluar', gaya: gantiPeran ? GayaTombol.utama : GayaTombol.bahaya, onTap: () => Navigator.pop(context, true)),
      ],
    );
    if (yakin != true) return;
    await sesi.keluar();
    router.go(gantiPeran ? '/peran' : '/');
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala(this.user);

  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final nama = user['nama'] as String;
    final peran = Peran.values.byName(user['peran'] as String).label;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Row(
        spacing: 14,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: w.navy,
            child: ExcludeSemantics(
              child: Text(
                inisial(nama),
                style: Teks.t2.copyWith(color: w.diNavy, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: Teks.t3),
                Text(user['is_demo'] == true ? '$peran. Akun demo' : '$peran. Nomor HP terverifikasi', style: Teks.sub.copyWith(color: w.tinta2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/format.dart';
import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../akun/formulir.dart';
import '../belanja/data.dart';
import '../admin/kasus.dart';
import '../belanja/produk_ui.dart';
import '../penjual/penjual_ui.dart';
import '../penjual/data.dart';

/// Diambil ulang setiap kali sesi berganti.
final profilProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  // Setelah keluar tidak ada yang perlu diambil. Router segera menutup layar ini.
  if (ref.watch(sesiProvider) == null) return Completer<Map<String, dynamic>>().future;
  return (await ref.read(apiProvider).ambil('/saya'))['user'] as Map<String, dynamic>;
});

/// Layar 07. Baris untuk layar yang belum jadi ditambahkan di langkahnya.
class LayarProfil extends ConsumerWidget {
  const LayarProfil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider);
    final pembeli = ref.watch(sesiProvider)?.peran == Peran.pembeli;
    final utama = pembeli ? ref.watch(alamatProvider).value?.where((a) => a.utama).firstOrNull : null;
    return Halaman(
      judul: 'Profil',
      aksi: switch (ref.watch(sesiProvider)?.peran) {
        Peran.pembeli => const TombolKeranjang(),
        Peran.admin => const TombolTindakan(),
        null => null,
        _ => const TombolPenawaran(),
      },
      akar: true,
      tab: '/profil',
      onSegarkan: () => ref.refresh(profilProvider.future).then((_) {}, onError: (_) {}),
      isi: [
        ...switch (profil) {
          AsyncValue(:final value?) => [
            _Kepala(value),
            if (pembeli)
              Grup(
                anak: [
                  Baris(ikon: 'cart', judul: 'Keranjang', onTap: () => context.push('/keranjang')),
                  Baris(ikon: 'chart', judul: 'Riwayat harga', onTap: () => context.push('/harga')),
                  Baris(ikon: 'shield', judul: 'Garansi segar', onTap: () => context.push('/garansi')),
                ],
              ),
            Grup(
              anak: [
                Baris(ikon: 'user', judul: 'Data diri', onTap: () => _dataDiri(context, value)),
                if (ref.watch(sesiProvider)?.peran.penjual ?? false) Baris(ikon: 'chart', judul: 'Statistik', onTap: () => context.push('/statistik')),
                if (ref.watch(sesiProvider)?.peran.penjual ?? false) Baris(ikon: 'wifi', judul: 'Draf offline', onTap: () => context.push('/draf')),
                // Hanya penjual yang punya ongkos antar.
                if (value['ongkir'] case final int ongkir)
                  Baris(
                    ikon: 'truck',
                    judul: 'Ongkos antar',
                    kanan: Text(rupiah(ongkir), style: Teks.sub.copyWith(color: context.w.tinta2)),
                    onTap: () => _ongkir(context, ongkir),
                  ),
                if (pembeli)
                  Baris(
                    ikon: 'pin',
                    judul: 'Alamat',
                    kanan: utama == null ? null : Text(utama.nama, style: Teks.sub.copyWith(color: context.w.tinta2)),
                    onTap: () => context.push('/alamat'),
                  ),
                if (ref.watch(sesiProvider)?.peran == Peran.admin) ...[
                  Baris(ikon: 'chart', judul: 'Harga acuan', onTap: () => context.push('/admin/harga')),
                  Baris(ikon: 'users', judul: 'Laporan bulanan', onTap: () => context.push('/admin/laporan')),
                  Baris(ikon: 'check', judul: 'Daftar tindakan', onTap: () => context.push('/admin/tindakan')),
                  Baris(ikon: 'doc', judul: 'Audit log', onTap: () => context.push('/admin/audit')),
                ],
                Baris(
                  ikon: 'chat',
                  judul: switch (ref.watch(sesiProvider)?.peran) {
                    Peran.pembeli => 'Chat penjual',
                    Peran.admin => 'Pesan masuk',
                    _ => 'Chat pembeli',
                  },
                  onTap: () => context.push('/chat'),
                ),
                Baris(ikon: 'gear', judul: 'Pengaturan', onTap: () => context.push('/pengaturan')),
                if (ref.watch(sesiProvider)?.peran != Peran.admin) Baris(ikon: 'chat', judul: 'Bantuan', onTap: () => context.push('/bantuan')),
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

  Future<void> _ongkir(BuildContext context, int ongkir) async {
    final pesan = await bukaLembar<String>(context, judul: 'Ongkos antar', isi: (_) => [_FormOngkir(ongkir)]);
    if (pesan != null && context.mounted) tampilkanPesan(context, pesan);
  }

  void _dataDiri(BuildContext context, Map<String, dynamic> user) => bukaLembar<void>(
    context,
    judul: 'Data diri',
    isi: (_) => [
      Grup(
        anak: [
          for (final (label, isi) in [('Nama', user['nama']), ('Nomor HP', user['no_hp']), ('Email', user['email'])]) Baris(judul: '$isi', keterangan: label),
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
          Avatar(nama, ukuran: 64),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: Teks.t3),
                Text(user['is_demo'] == true ? '$peran. Akun demo' : '$peran. Email terverifikasi', style: Teks.sub.copyWith(color: w.tinta2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FormOngkir extends ConsumerStatefulWidget {
  const _FormOngkir(this.ongkir);

  final int ongkir;

  @override
  ConsumerState<_FormOngkir> createState() => _FormOngkirState();
}

class _FormOngkirState extends KeadaanFormulir<_FormOngkir> {
  late final _isi = TextEditingController(text: ribuan(widget.ongkir));

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final nilai = bacaAngka(_isi.text);
    final sah = nilai != null && nilai == nilai.roundToDouble() && nilai >= 0 && nilai <= 200000;
    if (!periksa({'ongkir': sah ? null : 'Isi angka 0 sampai 200.000'})) return;
    await kirim(() async {
      await ref.read(aksiTokoProvider).ubahOngkir(nilai!.round());
      ref.invalidate(profilProvider);
      if (mounted) Navigator.pop(context, 'Ongkos antar diperbarui');
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Grup(
        anak: [Kolom(label: 'Ongkos sekali antar (Rp)', isi: _isi, jenis: TextInputType.number, galat: galat['ongkir'], onSelesai: _simpan)],
      ),
      if (galatUmum != null) KotakGalat(galatUmum!),
      const SizedBox(height: 14),
      Tombol('Simpan', memuat: memuat, onTap: _simpan),
    ],
  );
}

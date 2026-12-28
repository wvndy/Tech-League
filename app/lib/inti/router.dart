import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../fitur/admin/audit.dart';
import '../fitur/admin/detail_kasus.dart';
import '../fitur/admin/kasus.dart';
import '../fitur/admin/moderasi.dart';
import '../fitur/admin/ringkasan.dart';
import '../fitur/penjual/statistik.dart';
import '../fitur/penjual/listing/draf_offline.dart';
import '../fitur/admin/tindakan.dart';
import '../fitur/agen/agen.dart';
import '../fitur/agen/draf.dart';
import '../fitur/agen/sesuaikan.dart';
import '../fitur/akun/daftar.dart';
import '../fitur/akun/lupa_sandi.dart';
import '../fitur/akun/masuk.dart';
import '../fitur/akun/otp.dart';
import '../fitur/akun/pilih_peran.dart';
import '../fitur/akun/splash.dart';
import '../fitur/bantuan/bantuan.dart';
import '../fitur/belanja/alamat.dart';
import '../fitur/belanja/beranda.dart';
import '../fitur/belanja/detail_produk.dart';
import '../fitur/belanja/katalog.dart';
import '../fitur/belanja/keranjang.dart';
import '../fitur/belanja/penjual.dart';
import '../fitur/chat/chat.dart';
import '../fitur/harga/riwayat_harga.dart';
import '../fitur/notifikasi/notifikasi.dart';
import '../fitur/penjual/detail_penawaran.dart';
import '../fitur/penjual/kirim_resi.dart';
import '../fitur/penjual/listing/buat_listing.dart';
import '../fitur/penjual/listing/draf_listing.dart';
import '../fitur/penjual/listing/klarifikasi.dart';
import '../fitur/penjual/penawaran.dart';
import '../fitur/penjual/pesanan_masuk.dart';
import '../fitur/penjual/produk_saya.dart';
import '../fitur/penjual/toko.dart';
import '../fitur/pesanan/bayar.dart';
import '../fitur/pesanan/checkout.dart';
import '../fitur/pesanan/garansi.dart';
import '../fitur/pesanan/lacak.dart';
import '../fitur/pesanan/lapor.dart';
import '../fitur/pesanan/riwayat.dart';
import '../fitur/pesanan/terima.dart';
import '../fitur/pesanan/ulasan.dart';
import '../fitur/profil/pengaturan.dart';
import '../fitur/profil/profil.dart';
import 'peran.dart';
import 'sesi.dart';

const _umum = {'/', '/peran', '/masuk', '/daftar', '/otp', '/lupa-sandi'};

/// Pindah tab tidak memakai animasi geser.
GoRoute _tab(String rute, Widget Function(GoRouterState) buat) => GoRoute(
  path: rute,
  pageBuilder: (_, state) => NoTransitionPage(key: state.pageKey, child: buat(state)),
);

int _id(GoRouterState state) => int.parse(state.pathParameters['id']!);

final routerProvider = Provider<GoRouter>((ref) {
  final ubah = ValueNotifier(0);
  ref.listen(sesiProvider, (_, _) => ubah.value++);
  ref.onDispose(ubah.dispose);

  final router = GoRouter(
    refreshListenable: ubah,
    redirect: (context, state) {
      final sesi = ref.read(sesiProvider);
      final umum = _umum.contains(state.matchedLocation);
      if (sesi == null) {
        if (!umum) return '/';
        if (state.matchedLocation == '/otp' && ref.read(otpProvider) == null) return '/masuk';
        return null;
      }
      return umum ? tabUntuk(sesi.peran).first.rute : null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LayarSplash()),
      GoRoute(path: '/peran', builder: (_, _) => const LayarPilihPeran()),
      GoRoute(path: '/masuk', builder: (_, _) => const LayarMasuk()),
      GoRoute(path: '/daftar', builder: (_, _) => const LayarDaftar()),
      GoRoute(path: '/otp', builder: (_, _) => const LayarOtp()),
      GoRoute(path: '/lupa-sandi', builder: (_, _) => const LayarLupaSandi()),
      _tab('/beranda', (_) => const LayarBeranda()),
      _tab('/katalog', (state) => LayarKatalog(kategori: state.uri.queryParameters['kategori'])),
      GoRoute(
        path: '/ai',
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: LayarAgen(tulis: state.uri.queryParameters.containsKey('tulis')),
        ),
        // Layar di bawahnya, jadi tombol kembali selalu menuju percakapan.
        routes: [
          GoRoute(path: 'draf', builder: (_, _) => const LayarDraf()),
          GoRoute(path: 'sesuaikan', builder: (_, _) => const LayarSesuaikan()),
        ],
      ),
      GoRoute(
        path: '/pesanan',
        pageBuilder: (_, state) => NoTransitionPage(key: state.pageKey, child: const LayarRiwayat()),
        // Setelah membayar, tombol kembali menuju daftar pesanan, bukan checkout.
        routes: [
          GoRoute(
            path: r':id(\d+)',
            builder: (_, state) => LayarLacak(id: _id(state)),
            routes: [
              GoRoute(
                path: 'bayar',
                builder: (_, state) => LayarBayar(id: _id(state)),
              ),
              GoRoute(
                path: 'terima',
                builder: (_, state) => LayarTerima(id: _id(state)),
              ),
              GoRoute(
                path: 'lapor',
                builder: (_, state) => LayarLapor(id: _id(state)),
              ),
              GoRoute(
                path: 'ulasan',
                builder: (_, state) => LayarUlasan(id: _id(state)),
              ),
            ],
          ),
        ],
      ),
      _tab('/toko', (_) => const LayarToko()),
      _tab('/toko/produk', (_) => const LayarProdukSaya()),
      GoRoute(
        path: '/toko/listing',
        pageBuilder: (_, state) => NoTransitionPage(key: state.pageKey, child: const LayarBuatListing()),
        // Layar di bawahnya, jadi tombol kembali selalu menuju foto dan cerita.
        routes: [
          GoRoute(path: 'lengkapi', builder: (_, _) => const LayarKlarifikasi()),
          GoRoute(path: 'draf', builder: (_, _) => const LayarDrafListing()),
        ],
      ),
      _tab('/toko/pesanan', (_) => const LayarPesananMasuk()),
      _tab('/toko/penawaran', (_) => const LayarPenawaran()),
      GoRoute(
        path: r'/toko/penawaran/:id(\d+)',
        builder: (_, state) => LayarDetailPenawaran(id: _id(state)),
      ),
      GoRoute(
        path: r'/toko/pengiriman/:id(\d+)',
        builder: (_, state) => LayarKirimResi(id: _id(state)),
      ),
      GoRoute(
        path: '/admin',
        pageBuilder: (_, state) => NoTransitionPage(key: state.pageKey, child: const LayarKasus()),
        routes: [
          GoRoute(
            path: r'kasus/:id(\d+)',
            builder: (_, state) => LayarDetailKasus(id: _id(state)),
          ),
          GoRoute(path: 'tindakan', builder: (_, _) => const LayarTindakan()),
          GoRoute(path: 'audit', builder: (_, _) => const LayarAudit()),
        ],
      ),
      _tab('/admin/moderasi', (_) => const LayarModerasi()),
      _tab('/admin/ai', (_) => const LayarTindakan(tab: true)),
      _tab('/admin/transaksi', (_) => const LayarTransaksi()),
      _tab('/profil', (_) => const LayarProfil()),
      GoRoute(path: '/notifikasi', builder: (_, _) => const LayarNotifikasi()),
      GoRoute(path: '/chat', builder: (_, _) => const LayarDaftarChat()),
      GoRoute(path: '/bantuan', builder: (_, _) => const LayarBantuan()),
      GoRoute(path: '/garansi', builder: (_, _) => const LayarGaransi()),
      GoRoute(path: '/admin/harga', builder: (_, _) => const LayarHargaAcuan()),
      GoRoute(path: '/admin/laporan', builder: (_, _) => const LayarLaporanAdmin()),
      GoRoute(path: '/statistik', builder: (_, _) => const LayarStatistik()),
      GoRoute(path: '/draf', builder: (_, _) => const LayarDrafOffline()),
      GoRoute(path: '/harga', builder: (_, state) => LayarRiwayatHarga(komoditas: state.uri.queryParameters['komoditas'] ?? '')),
      GoRoute(
        path: r'/chat/:id(\d+)',
        builder: (_, state) => LayarChat(id: _id(state)),
      ),
      GoRoute(path: '/pengaturan', builder: (_, _) => const LayarPengaturan()),
      GoRoute(path: '/alamat', builder: (_, _) => const LayarAlamat()),
      GoRoute(path: '/keranjang', builder: (_, _) => const LayarKeranjang()),
      GoRoute(path: '/checkout', builder: (_, _) => const LayarCheckout()),
      GoRoute(
        path: r'/produk/:id(\d+)',
        builder: (_, state) => LayarDetailProduk(id: _id(state)),
      ),
      GoRoute(
        path: r'/penjual/:id(\d+)',
        builder: (_, state) => LayarPenjual(id: _id(state)),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

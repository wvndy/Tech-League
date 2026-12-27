import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../fitur/akun/daftar.dart';
import '../fitur/akun/lupa_sandi.dart';
import '../fitur/akun/masuk.dart';
import '../fitur/akun/otp.dart';
import '../fitur/akun/pilih_peran.dart';
import '../fitur/akun/splash.dart';
import '../fitur/profil/pengaturan.dart';
import '../fitur/profil/profil.dart';
import '../komponen/bilah_tab.dart';
import 'peran.dart';
import 'sesi.dart';

const _umum = {'/', '/peran', '/masuk', '/daftar', '/otp', '/lupa-sandi'};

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
      ShellRoute(
        builder: (_, state, anak) => Stack(
          children: [
            anak,
            BilahTab(lokasi: state.matchedLocation),
          ],
        ),
        routes: [
          GoRoute(
            path: '/profil',
            builder: (_, _) => const LayarProfil(),
            routes: [GoRoute(path: 'pengaturan', builder: (_, _) => const LayarPengaturan())],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

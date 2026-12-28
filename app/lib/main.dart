import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'inti/penyimpanan.dart';
import 'inti/router.dart';
import 'inti/setelan.dart';
import 'inti/tema.dart';
import 'komponen/kaca.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await muatKaca();
  var awal = const <String, String>{};
  try {
    awal = await const Penyimpanan().bacaSemua();
  } on Exception {
    // Penyimpanan rusak: mulai dari keadaan belum masuk, jangan gagal terbuka.
  }
  // retry dimatikan supaya galat langsung tampil dengan tombol coba lagi.
  runApp(ProviderScope(retry: (_, _) => null, overrides: [dataAwalProvider.overrideWithValue(awal)], child: const AplikasiJala()));
}

class AplikasiJala extends ConsumerWidget {
  const AplikasiJala({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gelap = ref.watch(setelanProvider.select((s) => s.gelap));
    return MaterialApp.router(
      title: 'JALA',
      debugShowCheckedModeBanner: false,
      theme: temaJala(gelap ? Brightness.dark : Brightness.light),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

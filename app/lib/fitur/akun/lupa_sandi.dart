import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/kolom.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import 'formulir.dart';

/// Layar 06.
class LayarLupaSandi extends ConsumerStatefulWidget {
  const LayarLupaSandi({super.key});

  @override
  ConsumerState<LayarLupaSandi> createState() => _LayarLupaSandiState();
}

class _LayarLupaSandiState extends KeadaanFormulir<LayarLupaSandi> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _kirimTautan() async {
    if (!periksa({'email': Periksa.email(_email.text)})) return;
    await kirim(() async {
      final jawab = await ref.read(apiProvider).kirim('/lupa-sandi', {'email': _email.text.trim()});
      if (!mounted) return;
      tampilkanPesan(context, '${jawab['message']}');
      context.canPop() ? context.pop() : context.go('/masuk');
    });
  }

  @override
  Widget build(BuildContext context) => Halaman(
    judul: 'Atur ulang sandi',
    keterangan: 'Kami kirim tautan ke emailmu. Berlaku 30 menit.',
    isi: [
      Grup(
        anak: [
          Kolom(
            label: 'Email terdaftar',
            isi: _email,
            contoh: 'nama@email.com',
            jenis: TextInputType.emailAddress,
            galat: galat['email'],
            isiOtomatis: AutofillHints.email,
            onSelesai: _kirimTautan,
          ),
        ],
      ),
      if (galatUmum != null) KotakGalat(galatUmum!),
    ],
    dok: [Tombol(memuat ? 'Mengirim' : 'Kirim tautan', kaca: true, memuat: memuat, onTap: _kirimTautan)],
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../inti/api.dart';
import '../../inti/peran.dart';
import '../../inti/sesi.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/kolom.dart';
import '../../komponen/tombol.dart';
import 'formulir.dart';

/// Layar 04.
class LayarDaftar extends ConsumerStatefulWidget {
  const LayarDaftar({super.key});

  @override
  ConsumerState<LayarDaftar> createState() => _LayarDaftarState();
}

class _LayarDaftarState extends KeadaanFormulir<LayarDaftar> {
  late final Peran _peran = ref.read(peranPilihanProvider);
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  final _email = TextEditingController();
  final _sandi = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nama, _hp, _email, _sandi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!periksa({
      'name': Periksa.nama(_nama.text),
      'no_hp': Periksa.hp(_hp.text),
      'email': Periksa.email(_email.text),
      'password': Periksa.sandi(_sandi.text),
    })) {
      return;
    }
    await kirim(() async {
      final jawab = await ref.read(apiProvider).kirim('/daftar', {
        'name': _nama.text.trim(),
        'no_hp': _hp.text,
        'email': _email.text.trim(),
        'password': _sandi.text,
        'peran': _peran.name,
      });
      ref.read(otpProvider.notifier).terima(jawab);
      // Akunnya sudah dibuat, jadi kembali dari OTP menuju Masuk, bukan form ini.
      if (mounted) context.pushReplacement('/otp');
    });
  }

  @override
  Widget build(BuildContext context) => Halaman(
    judul: 'Buat akun',
    keterangan: 'Sebagai ${_peran.label}.',
    isi: [
      Grup(
        anak: [
          Kolom(label: 'Nama lengkap', isi: _nama, contoh: 'Nama atau nama warung', galat: galat['name'], isiOtomatis: AutofillHints.name),
          Kolom(label: 'Nomor HP', isi: _hp, contoh: '08', jenis: TextInputType.phone, galat: galat['no_hp'], isiOtomatis: AutofillHints.telephoneNumber),
          Kolom(
            label: 'Email',
            isi: _email,
            contoh: 'nama@email.com',
            jenis: TextInputType.emailAddress,
            galat: galat['email'],
            isiOtomatis: AutofillHints.email,
          ),
          Kolom(
            label: 'Kata sandi',
            isi: _sandi,
            contoh: 'Minimal 8 karakter',
            sandi: true,
            galat: galat['password'],
            isiOtomatis: AutofillHints.newPassword,
            onSelesai: _daftar,
          ),
        ],
      ),
      if (galatUmum != null) KotakGalat(galatUmum!),
      const Petunjuk('lock', 'Kode verifikasi dikirim ke emailmu. Datamu dipakai untuk transaksi dan pengiriman saja.'),
    ],
    dok: [Tombol(memuat ? 'Membuat akun' : 'Kirim kode verifikasi', kaca: true, memuat: memuat, onTap: _daftar)],
  );
}

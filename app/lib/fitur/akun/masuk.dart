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

/// Layar 03.
class LayarMasuk extends ConsumerStatefulWidget {
  const LayarMasuk({super.key});

  @override
  ConsumerState<LayarMasuk> createState() => _LayarMasukState();
}

class _LayarMasukState extends KeadaanFormulir<LayarMasuk> {
  late final Peran _peran = ref.read(peranPilihanProvider);
  late final _email = TextEditingController(text: _peran.emailDemo);
  late final _hp = TextEditingController(text: _peran.hpDemo);
  final _sandi = TextEditingController(text: Peran.sandiDemo);
  bool _pakaiHp = false;

  @override
  void dispose() {
    _email.dispose();
    _hp.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    final login = _pakaiHp ? _hp.text : _email.text;
    if (!periksa({'login': _pakaiHp ? Periksa.hp(login) : Periksa.email(login), 'password': Periksa.sandi(_sandi.text)})) return;
    await kirim(
      () async {
        final jawab = await ref.read(apiProvider).kirim('/masuk', {'login': login.trim(), 'password': _sandi.text});
        await ref.read(sesiProvider.notifier).mulai(jawab);
      },
      tangani: (e) {
        // Akun benar, tetapi nomor HP belum diverifikasi.
        if (e.kode != 403 || e.data['verifikasi_id'] == null) return false;
        ref.read(otpProvider.notifier).terima(e.data);
        context.push('/otp');
        return true;
      },
    );
  }

  @override
  Widget build(BuildContext context) => Halaman(
    judul: 'Masuk',
    keterangan: 'Sebagai ${_peran.label}.',
    isi: [
      Segmen(pilihan: const {false: 'Email', true: 'Nomor HP'}, terpilih: _pakaiHp, onPilih: (v) => setState(() => _pakaiHp = v)),
      Grup(
        anak: [
          if (_pakaiHp)
            Kolom(
              key: const ValueKey('hp'),
              label: 'Nomor HP',
              isi: _hp,
              jenis: TextInputType.phone,
              galat: galat['login'],
              isiOtomatis: AutofillHints.telephoneNumber,
            )
          else
            Kolom(
              key: const ValueKey('email'),
              label: 'Email',
              isi: _email,
              jenis: TextInputType.emailAddress,
              galat: galat['login'],
              isiOtomatis: AutofillHints.email,
            ),
          Kolom(label: 'Kata sandi', isi: _sandi, sandi: true, galat: galat['password'], isiOtomatis: AutofillHints.password, onSelesai: _masuk),
        ],
      ),
      if (galatUmum != null) KotakGalat(galatUmum!),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Tautan('Lupa kata sandi?', onTap: () => context.push('/lupa-sandi')),
        ),
      ),
      Petunjuk('user', 'Terisi akun demo ${_peran.label}. Ganti jika kamu punya akun sendiri.'),
    ],
    dok: [
      Tombol(memuat ? 'Memeriksa' : 'Masuk', kaca: true, memuat: memuat, onTap: _masuk),
      // Akun admin tidak bisa dibuat sendiri, jadi tombolnya tidak ditampilkan.
      if (_peran != Peran.admin) Tombol('Buat akun baru', kaca: true, gaya: GayaTombol.kedua, onTap: () => context.push('/daftar')),
    ],
  );
}

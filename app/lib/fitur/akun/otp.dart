import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/sesi.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import 'formulir.dart';

/// Layar 05. Kode dibuat server, dikirim ke email, lalu diperiksa server.
class LayarOtp extends ConsumerStatefulWidget {
  const LayarOtp({super.key});

  @override
  ConsumerState<LayarOtp> createState() => _LayarOtpState();
}

class _LayarOtpState extends KeadaanFormulir<LayarOtp> {
  final _kode = TextEditingController();
  final _fokus = FocusNode();

  @override
  void initState() {
    super.initState();
    _kode.addListener(() => setState(() {}));
    _fokus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _kode.dispose();
    _fokus.dispose();
    super.dispose();
  }

  Future<void> _verifikasi() async {
    if (!periksa({'kode': _kode.text.length == 6 ? null : 'Isi 6 angka dulu.'})) return;
    await kirim(() async {
      final jawab = await ref.read(apiProvider).kirim('/otp/verifikasi', {'verifikasi_id': ref.read(otpProvider)!.id, 'kode': _kode.text});
      await ref.read(sesiProvider.notifier).mulai(jawab);
    });
  }

  Future<void> _kirimUlang() => kirim(() async {
    final jawab = await ref.read(apiProvider).kirim('/otp/kirim-ulang', {'verifikasi_id': ref.read(otpProvider)!.id});
    ref.read(otpProvider.notifier).terima(jawab);
    if (!mounted) return;
    _kode.clear();
    setState(() => galat = {});
    tampilkanPesan(context, 'Kode baru dikirim');
  });

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final otp = ref.watch(otpProvider)!;
    final salah = galat['kode'] ?? galatUmum;
    return Halaman(
      judul: 'Cek emailmu',
      keterangan: 'Kode 6 angka dikirim ke ${otp.email}.',
      isi: [
        const SizedBox(height: 16),
        SizedBox(
          height: 60,
          child: Stack(
            children: [
              ExcludeSemantics(
                child: Row(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < 6; i++)
                      Expanded(
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: w.permukaan,
                            borderRadius: BorderRadius.circular(18),
                            border: salah != null
                                ? Border.all(color: w.merah, width: 2)
                                : _fokus.hasFocus && i == _kode.text.length.clamp(0, 5)
                                ? Border.all(color: w.utama, width: 2)
                                : Border.all(color: w.garis),
                          ),
                          child: Text(i < _kode.text.length ? _kode.text[i] : '', style: Teks.t1.copyWith(fontSize: 26, fontWeight: FontWeight.w600)),
                        ),
                      ),
                  ],
                ),
              ),
              // Satu kolom tak terlihat di atas enam kotak, supaya tempel dan isi otomatis bekerja.
              Positioned.fill(
                child: Semantics(
                  label: 'Kode 6 angka',
                  child: TextField(
                    controller: _kode,
                    focusNode: _fokus,
                    autofocus: true,
                    showCursor: false,
                    enableInteractiveSelection: false,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(border: InputBorder.none),
                    onSubmitted: (_) => _verifikasi(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 18),
            child: Text(salah ?? '', style: Teks.foot.copyWith(color: w.merah)),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Tautan('Kirim ulang kode', onTap: memuat ? null : _kirimUlang),
        ),
        const Petunjuk('alert', 'Email belum masuk? Cek folder Spam atau Promosi.'),
        const Petunjuk('shield', 'Jangan berikan kode ini ke siapa pun, termasuk yang mengaku admin JALA.'),
      ],
      dok: [Tombol('Verifikasi', kaca: true, memuat: memuat, onTap: _verifikasi)],
    );
  }
}

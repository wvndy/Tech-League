import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../inti/api.dart';
import '../../inti/tema.dart';
import '../../komponen/daftar.dart';
import '../../komponen/halaman.dart';
import '../../komponen/keadaan.dart';
import '../../komponen/kolom.dart';
import '../../komponen/lembar.dart';
import '../../komponen/tombol.dart';
import '../akun/formulir.dart';
import 'data.dart';
import 'model.dart';
import 'produk_ui.dart';

/// Layar 08.
class LayarAlamat extends ConsumerWidget {
  const LayarAlamat({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Halaman(
    judul: 'Alamat',
    tab: '/profil',
    aksi: const TombolKeranjang(),
    onSegarkan: () => ref.refresh(alamatProvider.future).then((_) {}, onError: (_) {}),
    isi: tampilkan(
      ref.watch(alamatProvider),
      onCobaLagi: () => ref.invalidate(alamatProvider),
      tinggi: const [150, 52],
      isi: (daftar) => [
        if (daftar.isEmpty)
          const Keadaan(ikon: 'pin', judul: 'Belum ada alamat', keterangan: 'Tambah alamat supaya barang bisa dikirim.')
        else
          Grup(
            anak: [
              for (final a in daftar)
                Baris(
                  ikon: 'pin',
                  judul: a.nama,
                  keterangan: [a.alamat, ?a.patokan].join('\n'),
                  panah: false,
                  kanan: a.utama ? const _Utama() : null,
                  onTap: a.utama ? null : () => _jadikanUtama(context, ref, a),
                ),
            ],
          ),
        const SizedBox(height: 14),
        Tombol(
          'Tambah alamat',
          gaya: GayaTombol.kedua,
          onTap: () async {
            final tersimpan = await bukaLembar<bool>(context, judul: 'Tambah alamat', isi: (_) => const [_FormAlamat()]);
            if (tersimpan == true && context.mounted) tampilkanPesan(context, 'Alamat tersimpan');
          },
        ),
        if (daftar.length > 1) const Petunjuk('pin', 'Ketuk alamat untuk menjadikannya alamat utama.'),
      ],
    ),
  );

  Future<void> _jadikanUtama(BuildContext context, WidgetRef ref, Alamat a) async {
    try {
      await ref.read(alamatProvider.notifier).jadikanUtama(a.id);
      if (context.mounted) tampilkanPesan(context, '${a.nama} jadi alamat utama');
    } on GalatApi catch (e) {
      if (context.mounted) tampilkanPesan(context, e.pesan);
    }
  }
}

class _Utama extends StatelessWidget {
  const _Utama();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
    decoration: BoxDecoration(color: context.w.utamaLembut, borderRadius: BorderRadius.circular(11)),
    child: Text(
      'Utama',
      style: Teks.foot.copyWith(color: context.w.utamaTinta, fontWeight: FontWeight.w600),
    ),
  );
}

class _FormAlamat extends ConsumerStatefulWidget {
  const _FormAlamat();

  @override
  ConsumerState<_FormAlamat> createState() => _FormAlamatState();
}

class _FormAlamatState extends KeadaanFormulir<_FormAlamat> {
  final _nama = TextEditingController();
  final _alamat = TextEditingController();

  @override
  void dispose() {
    _nama.dispose();
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final nama = _nama.text.trim(), alamat = _alamat.text.trim();
    if (!periksa({'nama': nama.length < 2 ? 'Isi nama tempat' : null, 'alamat': alamat.length < 10 ? 'Alamat minimal 10 huruf' : null})) return;
    await kirim(() async {
      await ref.read(alamatProvider.notifier).tambah(nama, alamat);
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Grup(
        anak: [
          Kolom(label: 'Nama tempat', isi: _nama, contoh: 'Contoh: Warung cabang', galat: galat['nama']),
          Kolom(label: 'Alamat lengkap', isi: _alamat, contoh: 'Jalan, kelurahan, kota', galat: galat['alamat'], onSelesai: _simpan),
        ],
      ),
      if (galatUmum != null) KotakGalat(galatUmum!),
      const SizedBox(height: 14),
      Tombol(memuat ? 'Menyimpan' : 'Simpan alamat', memuat: memuat, onTap: _simpan),
    ],
  );
}

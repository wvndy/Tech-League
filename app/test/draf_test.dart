import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat_uji.dart';

/// PNG 1x1.
final _foto = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

void main() {
  testWidgets('listing tanpa sinyal tersimpan sebagai draf lalu bisa dikirim', (t) async {
    final server = ServerUji();
    server.rute['/saya'] = (_) => (200, {'user': akun('nelayan')['user']});
    server.rute['/penjual/listing/nilai'] = (_) => (
      200,
      {
        'data': {'id': 'r1', 'status': 'gagal', 'masukan': '', 'langkah': [], 'riwayat': [], 'pertanyaan': [], 'alasan_gagal': 'Foto tidak jelas', 'produk_id': null, 'draf': null, 'jawaban': null, 'listing': null},
      },
    );
    final simpan = PenyimpananUji({'token': 'token-nelayan', 'peran': 'nelayan', 'uid': '1'});
    await bukaAplikasi(t, server, simpan, foto: _foto);

    await ketuk(t, 'AI');
    await ketuk(t, 'Foto hasil tangkapan');
    await ketuk(t, 'Buka kamera');
    await ketuk(t, 'Ketik saja');
    await t.enterText(find.byType(TextField), 'Selar kuning 30 kg');
    await t.pumpAndSettle();

    server.mati = true;
    await ketuk(t, 'Baca foto dan cerita');
    await ketuk(t, 'Simpan sebagai draf offline');
    expect(simpan.isi.keys.where((k) => k.startsWith('draf_1_')), hasLength(1));
    await t.pump(const Duration(seconds: 4));

    server.mati = false;
    await ketuk(t, 'Profil');
    await t.scrollUntilVisible(find.text('Draf offline'), 200, scrollable: find.byType(Scrollable).first);
    await ketuk(t, 'Draf offline');
    expect(find.text('Selar kuning 30 kg'), findsOneWidget);

    await ketuk(t, 'Kirim sekarang');
    expect(server.masuk.lastWhere((m) => m.$1 == '/penjual/listing/nilai').$2['teks'], 'Selar kuning 30 kg');
    expect(simpan.isi.keys.where((k) => k.startsWith('draf_')), isEmpty);
    expect(find.text('Foto tidak jelas'), findsOneWidget);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'penyimpanan.dart';

typedef Setelan = ({bool gelap, bool solid});

final setelanProvider = NotifierProvider<PengaturSetelan, Setelan>(PengaturSetelan.new);

class PengaturSetelan extends Notifier<Setelan> {
  @override
  Setelan build() {
    final awal = ref.read(dataAwalProvider);
    return (gelap: awal['gelap'] == '1', solid: awal['solid'] == '1');
  }

  Future<void> aturGelap(bool nyala) {
    state = (gelap: nyala, solid: state.solid);
    return ref.read(penyimpananProvider).tulis('gelap', nyala ? '1' : '0');
  }

  /// Kurangi transparansi: efek kaca diganti warna solid.
  Future<void> aturSolid(bool nyala) {
    state = (gelap: state.gelap, solid: nyala);
    return ref.read(penyimpananProvider).tulis('solid', nyala ? '1' : '0');
  }
}

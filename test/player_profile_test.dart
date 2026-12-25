import 'package:flutter_test/flutter_test.dart';

import 'package:balloon_barometer/models/player_profile.dart';

void main() {
  group('PlayerProfile', () {
    test('rentang balon mengikuti tinggi badan & tidak berlebihan', () {
      final p = PlayerProfile(heightCm: 170);

      // balon tertinggi = tinggi badan + 15 cm, tidak lebih
      expect(p.maxBalloonCm, 185);
      // arena sedikit lebih longgar dari balon tertinggi
      expect(p.maxReachCm, greaterThanOrEqualTo(p.maxBalloonCm));
      // balon terendah bisa dijangkau dengan jongkok
      expect(p.minBalloonCm, lessThan(60));
      // toleransi proporsional & wajar (18–28 cm)
      expect(p.toleranceCm, inExclusiveRange(17.9, 28.1));
    });

    test('toleransi dibatasi 18–28 cm untuk semua tinggi badan', () {
      expect(PlayerProfile(heightCm: 100).toleranceCm, 18.0);
      expect(PlayerProfile(heightCm: 250).toleranceCm, 28.0);
    });

    test('validasi tinggi badan', () {
      expect(PlayerProfile.fromCm(null), isNull);
      expect(PlayerProfile.fromCm(50), isNull); // terlalu kecil
      expect(PlayerProfile.fromCm(300), isNull); // terlalu besar
      expect(PlayerProfile.fromCm(170)?.heightCm, 170);
    });
  });
}

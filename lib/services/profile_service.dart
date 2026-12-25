import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_profile.dart';

class ProfileService {
  static const _kHeight = 'height_cm';
  static const _kBest = 'best_score';
  static const _kBattery = 'battery_saver';

  static Future<PlayerProfile?> loadProfile() async {
    final sp = await SharedPreferences.getInstance();
    return PlayerProfile.fromCm(sp.getDouble(_kHeight));
  }

  static Future<void> saveProfile(PlayerProfile p) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setDouble(_kHeight, p.heightCm);
  }

  static Future<int> loadBest() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getInt(_kBest) ?? 0;
  }

  /// Simpan skor jika lebih tinggi. Mengembalikan rekor terbaru.
  static Future<int> saveBestIfHigher(int score) async {
    final sp = await SharedPreferences.getInstance();
    final best = sp.getInt(_kBest) ?? 0;
    if (score > best) {
      await sp.setInt(_kBest, score);
      return score;
    }
    return best;
  }

  // ---- mode hemat baterai ----

  static Future<bool> loadBatterySaver() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_kBattery) ?? false;
  }

  static Future<void> saveBatterySaver(bool v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kBattery, v);
  }
}

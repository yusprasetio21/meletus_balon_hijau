class PlayerProfile {
  PlayerProfile({required this.heightCm});

  final double heightCm;

  /// Perkiraan tinggi dada (posisi kalibrasi ponsel di depan dada).
  double get chestCm => heightCm * 0.75;

  /// Batas atas arena (sedikit di atas kepala, hanya margin).
  double get maxReachCm => heightCm + 25;

  /// Balon tidak lebih tinggi dari tinggi badan + 15 cm (aman, tidak berlebihan).
  double get maxBalloonCm => heightCm + 15;

  /// Balon terendah — pemain harus jongkok.
  double get minBalloonCm => 30;

  /// Toleransi ketinggian agar balon pecah (scaled dengan tinggi badan).
  double get toleranceCm => (heightCm * 0.12).clamp(18.0, 28.0).toDouble();

  static PlayerProfile? fromCm(double? cm) =>
      (cm == null || cm < 100 || cm > 250) ? null : PlayerProfile(heightCm: cm);
}

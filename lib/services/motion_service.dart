import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Mendeteksi kemiringan badan/ponsel ke KIRI/KANAN (roll) dari accelerometer.
/// Dipakai untuk **aim horizontal** — melengkapi barometer yang mengurus
/// gerakan vertikal (angkat/jongkok).
///
/// Roll dihitung dari arah vektor gravitasi accelerometer. Tanda sumbu
/// berbeda antara iOS dan Android, jadi dinormalisasi otomatis dari sampel
/// awal (ponsel dipegang tegak di depan dada → sumbu Y dominan).
/// Hasilnya difilter low-pass agar gerakan halus dan tidak jitter.
class MotionService {
  MotionService._();
  static final MotionService instance = MotionService._();

  StreamSubscription<AccelerometerEvent>? _sub;
  final _tiltCtrl = StreamController<double>.broadcast();

  double _smooth = 0; // -1 (kiri) .. +1 (kanan), hasil low-pass
  double _axisSign = 0; // +1 / -1, dideteksi otomatis
  bool sensorAvailable = false;

  /// Miring sejauh ini (rentang penuh ±28°).
  static const double _fullRangeDeg = 28;

  Stream<double> get tilt => _tiltCtrl.stream;

  bool get calibrated => _axisSign != 0;

  void start() {
    _sub ??= accelerometerEventStream().listen(
      (e) {
        sensorAvailable = true;
        if (_axisSign == 0) {
          // kalibrasi tanda sumbu: ponsel tegak → |Y| dominan
          if (e.y.abs() > 3.0) _axisSign = e.y > 0 ? 1.0 : -1.0;
          return;
        }
        final upY = _axisSign * e.y;
        final upX = _axisSign * e.x;
        // roll: positif = badan/ponsel miring ke kanan
        final roll = math.atan2(-upX, upY.abs() < 1.0 ? 1.0 : upY);
        final t = (roll / (_fullRangeDeg * math.pi / 180))
            .clamp(-1.0, 1.0)
            .toDouble();
        _smooth = _smooth * 0.75 + t * 0.25; // low-pass: gerak halus
        _tiltCtrl.add(_smooth);
      },
      onError: (Object _) {
        sensorAvailable = false;
      },
    );
  }
}

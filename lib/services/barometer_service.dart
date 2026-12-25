import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Mengubah tekanan udara (barometer) menjadi perubahan ketinggian (cm)
/// relatif terhadap posisi kalibrasi terakhir.
///
/// - `pressures` : tekanan ter-smooth (hPa), selalu aktif.
/// - `deltas`    : perubahan ketinggian dalam cm, aktif setelah [calibrate].
class BarometerService {
  BarometerService._();
  static final BarometerService instance = BarometerService._();

  StreamSubscription<BarometerEvent>? _sub;
  final _pressureCtrl = StreamController<double>.broadcast();
  final _deltaCtrl = StreamController<double>.broadcast();

  Stream<double> get pressures => _pressureCtrl.stream;
  Stream<double> get deltas => _deltaCtrl.stream;

  double? _baseline; // hPa saat kalibrasi
  double? _smooth; // hPa hasil low-pass filter
  bool sensorAvailable = false;

  bool get calibrated => _baseline != null;

  void start() {
    _sub ??= barometerEventStream().listen(
      (e) {
        sensorAvailable = true;
        final p = e.pressure; // hPa
        final s = _smooth;
        _smooth = (s == null) ? p : s * 0.78 + p * 0.22;
        _pressureCtrl.add(_smooth!);
        if (_baseline != null) {
          _deltaCtrl.add(_deltaCm(_smooth!, _baseline!));
        }
      },
      onError: (Object _) {
        sensorAvailable = false;
      },
    );
  }

  /// Simpan tekanan saat ini sebagai titik nol (ponsel sejajar dada).
  void calibrate() {
    final s = _smooth;
    if (s != null) _baseline = s;
  }

  /// Barometric formula: 1 hPa ≈ 8,4 cm perubahan ketinggian.
  static double _deltaCm(double p, double p0) {
    final meters =
        44307.69 * (1 - math.pow(p / p0, 0.1902632).toDouble());
    final cm = meters * 100;
    if (cm.abs() < 2.5) return 0; // noise gate: abaikan getaran kecil
    return cm.clamp(-120.0, 160.0).toDouble();
  }
}

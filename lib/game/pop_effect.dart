import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';

/// Animasi letusan balon: cincin mengembang + pecahan terbang keluar.
/// Mode hemat (`light: true`) melewatkan pecahan agar lebih ringan.
class PopEffect extends PositionComponent {
  PopEffect({
    required ui.Offset center,
    this.golden = false,
    this.light = false,
  }) : super(
          position: Vector2(center.dx, center.dy),
          anchor: Anchor.center,
          size: Vector2.all(140),
          priority: 20,
        );

  final bool golden;

  /// Mode hemat: tanpa pecahan partikel.
  final bool light;

  double _life = 0;
  static const double _dur = 0.45;
  final List<List<double>> frags = List.generate(6, (i) {
    final a = i / 6 * math.pi * 2;
    return [math.cos(a), math.sin(a)];
  });

  @override
  void update(double dt) {
    super.update(dt);
    _life += dt;
    if (_life >= _dur) removeFromParent();
  }

  @override
  void render(ui.Canvas canvas) {
    final t = (_life / _dur).clamp(0.0, 1.0).toDouble();
    final c = ui.Color(golden ? 0xFFFFD54F : 0xFF2ECC71);
    final c2 = ui.Color(golden ? 0xFFFF8F00 : 0xFFA8E063);
    final center = ui.Offset(size.x / 2, size.y / 2);

    // cincin
    canvas.drawCircle(
      center,
      20 + 60 * t,
      ui.Paint()
        ..color = c.withOpacity(1 - t)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 6 * (1 - t) + 1,
    );

    // pecahan (dilewati di mode hemat)
    if (!light) {
      for (final f in frags) {
        final d = 18 + 70 * t;
        canvas.drawCircle(
          center + ui.Offset(f[0] * d, f[1] * d),
          5 * (1 - t) + 1,
          ui.Paint()..color = c2.withOpacity(1 - t),
        );
      }
    }

    // kilatan putih
    canvas.drawCircle(
      center,
      16 * (1 - t),
      ui.Paint()
        ..color = const ui.Color(0xFFFFFFFF).withOpacity(0.7 * (1 - t)),
    );
  }
}

/// Ledakan bom super meriah: kilatan inti putih-panas, 3 gelombang kejut
/// (putih -> oranye -> merah), lidah api radial, pecahan berapi-api dengan
/// gravitasi, percikan bara, dan asap mengepul. Dipadukan dengan guncangan
/// layar + flash merah dari BalloonGame.
class BoomEffect extends PositionComponent {
  BoomEffect({required ui.Offset center, this.light = false})
      : super(
          position: Vector2(center.dx, center.dy),
          anchor: Anchor.center,
          size: Vector2.all(360),
          priority: 25,
        );

  final bool light;

  double _life = 0;
  static const double _dur = 0.95;

  final _rng = math.Random();

  /// [dirX, dirY, kecepatan, ukuran, varianWarna]
  late final List<List<double>> frags =
      List.generate(light ? 8 : 14, (_) {
    final a = _rng.nextDouble() * math.pi * 2;
    return [
      math.cos(a),
      math.sin(a),
      130 + _rng.nextDouble() * 150,
      3 + _rng.nextDouble() * 4,
      _rng.nextDouble(),
    ];
  });

  late final List<List<double>> embers = light
      ? const []
      : List.generate(10, (_) {
          final a = _rng.nextDouble() * math.pi * 2;
          return [math.cos(a), math.sin(a), 220 + _rng.nextDouble() * 180];
        });

  /// [offsetX, offsetY, radiusAwal]
  late final List<List<double>> smokes =
      List.generate(light ? 3 : 5, (_) {
    final a = _rng.nextDouble() * math.pi * 2;
    return [
      math.cos(a) * 20,
      math.sin(a) * 12 - 18,
      12 + _rng.nextDouble() * 10,
    ];
  });

  @override
  void update(double dt) {
    super.update(dt);
    _life += dt;
    if (_life >= _dur) removeFromParent();
  }

  static double _easeOut(double x) => 1 - (1 - x) * (1 - x);

  @override
  void render(ui.Canvas canvas) {
    final t = (_life / _dur).clamp(0.0, 1.0).toDouble();
    final center = ui.Offset(size.x / 2, size.y / 2);

    // asap mengepul naik (muncul setelah kilatan)
    if (t > 0.15) {
      final st = ((t - 0.15) / 0.85).clamp(0.0, 1.0).toDouble();
      for (final s in smokes) {
        canvas.drawCircle(
          center + ui.Offset(s[0], s[1] - 80 * st),
          s[2] + 30 * st,
          ui.Paint()
            ..color =
                const ui.Color(0xFF3A3F4C).withOpacity(0.35 * (1 - st)),
        );
      }
    }

    // 3 gelombang kejut: putih -> oranye -> merah
    const ringCols = [0xFFFFFFFF, 0xFFFFB300, 0xFFFF5252];
    for (int i = 0; i < 3; i++) {
      final rt = ((t - 0.05 * i) / 0.75).clamp(0.0, 1.0).toDouble();
      if (rt <= 0 || rt >= 1) continue;
      canvas.drawCircle(
        center,
        24 + (130 + i * 55) * _easeOut(rt),
        ui.Paint()
          ..color = ui.Color(ringCols[i]).withOpacity(1 - rt)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = (10 - i * 2.5) * (1 - rt) + 1,
      );
    }

    // lidah api radial
    if (!light) {
      final at = (t / 0.55).clamp(0.0, 1.0).toDouble();
      if (at < 1) {
        final r1 = 36 + 110 * _easeOut(at);
        for (int i = 0; i < 10; i++) {
          final a = i / 10 * math.pi * 2 + 0.3;
          final dir = ui.Offset(math.cos(a), math.sin(a));
          canvas.drawLine(
            center + dir * 22,
            center + dir * r1,
            ui.Paint()
              ..color = ui.Color(i.isEven ? 0xFFFF9800 : 0xFFFFC107)
                  .withOpacity(0.9 * (1 - at))
              ..strokeWidth = 5 * (1 - at) + 1
              ..strokeCap = ui.StrokeCap.round,
          );
        }
      }
    }

    // pecahan berapi-api (dengan gravitasi)
    for (final f in frags) {
      final p = center +
          ui.Offset(f[0] * f[2] * t, f[1] * f[2] * t + 300 * t * t);
      final ui.Color col;
      if (f[4] < 0.25) {
        col = const ui.Color(0xFFFFFFFF);
      } else if (f[4] < 0.5) {
        col = const ui.Color(0xFFFFEB3B);
      } else if (f[4] < 0.75) {
        col = const ui.Color(0xFFFF9800);
      } else {
        col = const ui.Color(0xFFFF5252);
      }
      canvas.drawCircle(
        p,
        f[3] * (1 - t) + 0.8,
        ui.Paint()..color = col.withOpacity(1 - t),
      );
    }

    // percikan bara kecil yang cepat & bergravitasi
    for (final e in embers) {
      canvas.drawCircle(
        center +
            ui.Offset(e[0] * e[2] * t, e[1] * e[2] * t + 420 * t * t),
        2.2 * (1 - t) + 0.5,
        ui.Paint()
          ..color = const ui.Color(0xFFFFD54F).withOpacity(1 - t),
      );
    }

    // kilatan inti putih-panas -> kuning
    final ft = (t / 0.3).clamp(0.0, 1.0).toDouble();
    if (ft < 1) {
      canvas.drawCircle(
        center,
        26 + 70 * ft,
        ui.Paint()
          ..color =
              const ui.Color(0xFFFFFFFF).withOpacity(0.95 * (1 - ft)),
      );
      canvas.drawCircle(
        center,
        14 + 40 * ft,
        ui.Paint()
          ..color =
              const ui.Color(0xFFFFEB3B).withOpacity(0.9 * (1 - ft)),
      );
    }
  }
}

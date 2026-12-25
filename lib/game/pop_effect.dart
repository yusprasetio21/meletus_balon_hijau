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
      ui.Paint()..color = const ui.Color(0xFFFFFFFF).withOpacity(0.7 * (1 - t)),
    );
  }
}

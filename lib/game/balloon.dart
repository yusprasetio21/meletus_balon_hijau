import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' show Colors;

/// Balon hijau (kadang emas = bonus) yang melayang pada ketinggian tertentu
/// dalam satuan cm di atas tanah. Bergerak horizontal + naik-turun pelan.
class Balloon extends PositionComponent {
  Balloon({
    required this.altitudeCm,
    required this.vx,
    required this.minAltCm,
    required this.maxAltCm,
    this.golden = false,
    this.bobSpeed = 6.0,
  }) : super(size: Vector2(64, 96), priority: 5);

  final double vx; // px/s, horizontal
  final double minAltCm;
  final double maxAltCm;
  final bool golden;
  final double bobSpeed; // kecepatan naik-turun (cm/s), lebih kecil = hemat

  double altitudeCm; // ketinggian balon dari tanah (cm)
  double holdProgress = 0; // 0..1, terisi saat selaras dengan ponsel

  double _t = 0;
  late final double _bobPhase = math.Random().nextDouble() * 6.28;

  double get radius => 27;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    // naik-turun pelan agar pemain terus menyesuaikan posisi (olahraga!)
    final vy = bobSpeed * math.sin(_t * 0.9 + _bobPhase); // cm/s
    altitudeCm =
        (altitudeCm + vy * dt).clamp(minAltCm, maxAltCm).toDouble();
    position.x += vx * dt;
  }

  @override
  void render(ui.Canvas canvas) {
    final cx = size.x / 2;
    final cy = radius;
    final bodyFill = ui.Paint()
      ..color = golden ? const ui.Color(0xFFFFC93C) : const ui.Color(0xFF2ECC71);
    final bodyStroke = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = golden ? const ui.Color(0xFFB27A00) : const ui.Color(0xFF1E8A4C);

    // tali balon (bergoyang)
    final sway = math.sin(_t * 2.2) * 4;
    final path = ui.Path()
      ..moveTo(cx, cy + radius * 1.05)
      ..quadraticBezierTo(
          cx + sway, cy + radius * 1.05 + 14, cx - sway * 0.6, cy + radius * 1.05 + 26);
    canvas.drawPath(
      path,
      ui.Paint()
        ..color = const ui.Color(0x88FFFFFF)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // badan balon
    final rect = ui.Rect.fromCenter(
        center: ui.Offset(cx, cy), width: radius * 1.9, height: radius * 2.1);
    canvas.drawOval(rect, bodyFill);
    canvas.drawOval(rect, bodyStroke);

    // kilau
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx - radius * 0.45, cy - radius * 0.5),
        width: radius * 0.5,
        height: radius * 0.8,
      ),
      ui.Paint()..color = const ui.Color(0x4DFFFFFF),
    );

    // simpul
    final knot = ui.Path()
      ..moveTo(cx - 5, cy + radius * 1.0)
      ..lineTo(cx + 5, cy + radius * 1.0)
      ..lineTo(cx, cy + radius * 1.0 + 7)
      ..close();
    canvas.drawPath(knot, bodyFill);

    // cincin progres "tahan selaras untuk meletuskan"
    if (holdProgress > 0) {
      canvas.drawArc(
        ui.Rect.fromCircle(center: ui.Offset(cx, cy), radius: radius + 10),
        -math.pi / 2,
        math.pi * 2 * holdProgress,
        false,
        ui.Paint()
          ..color = Colors.white
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }
}

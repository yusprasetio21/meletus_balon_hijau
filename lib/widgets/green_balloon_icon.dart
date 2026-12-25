import 'package:flutter/material.dart';

/// Ikon balon HIJAU custom — pengganti emoji 🎈 yang selalu merah.
/// Digambar dengan CustomPaint agar warnanya konsisten dengan balon
/// di dalam game (0xFF2ECC71).
class GreenBalloonIcon extends StatelessWidget {
  const GreenBalloonIcon({super.key, this.size = 64});

  /// Tinggi total (badan + tali).
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 0.72,
      height: size,
      child: CustomPaint(painter: _GreenBalloonPainter()),
    );
  }
}

class _GreenBalloonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final bodyH = h * 0.74;
    final cx = w / 2;
    final cy = bodyH * 0.47;
    final rx = w * 0.46;
    final ry = bodyH * 0.52;

    // tali bergelombang
    final stringPath = Path()
      ..moveTo(cx, cy + ry * 1.06)
      ..quadraticBezierTo(
          cx + w * 0.14, cy + ry * 1.06 + bodyH * 0.16, cx, h * 0.97)
      ..quadraticBezierTo(
          cx - w * 0.10, h * 0.99, cx - w * 0.02, h * 0.995);
    canvas.drawPath(
      stringPath,
      Paint()
        ..color = const Color(0xB3FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..strokeCap = StrokeCap.round,
    );

    // simpul
    final knot = Path()
      ..moveTo(cx - rx * 0.18, cy + ry * 0.98)
      ..lineTo(cx + rx * 0.18, cy + ry * 0.98)
      ..lineTo(cx, cy + ry * 1.14)
      ..close();
    canvas.drawPath(knot, Paint()..color = const Color(0xFF2ECC71));

    // badan balon dengan gradasi radial (hilite kiri-atas)
    final body = Rect.fromCenter(
        center: Offset(cx, cy), width: rx * 2, height: ry * 2);
    canvas.drawOval(
      body,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 1.1,
          colors: [
            Color(0xFF7BE8A8),
            Color(0xFF2ECC71),
            Color(0xFF1E9E56),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(body),
    );
    canvas.drawOval(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..color = const Color(0xFF1E8A4C),
    );

    // kilau
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - rx * 0.36, cy - ry * 0.42),
        width: rx * 0.52,
        height: ry * 0.62,
      ),
      Paint()..color = const Color(0x59FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_GreenBalloonPainter oldDelegate) => false;
}

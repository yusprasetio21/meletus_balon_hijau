import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/material.dart' show Color, Colors, FontWeight, TextStyle;

import '../models/player_profile.dart';
import 'balloon.dart';
import 'pop_effect.dart';

enum GameMode { barometer, touch }

enum PlayState { playing, over }

class BalloonGame extends FlameGame {
  BalloonGame({required this.profile, required this.mode, this.onGameOver});

  final PlayerProfile profile;
  final GameMode mode;
  final void Function(int score)? onGameOver;

  // ---- state
  PlayState playState = PlayState.playing;
  int score = 0;
  int lives = 3;
  int level = 1;
  int combo = 0;
  int pops = 0;
  double phoneAltCm = 0; // perkiraan ketinggian ponsel dari tanah (cm)
  double _comboTimer = 0;
  double _spawnTimer = 1.0;
  final math.Random _rng = math.Random();

  // ---- mode hemat baterai (device lawas)
  bool batterySaver = false;
  late final ui.Paint _skyPaint;
  late final ui.Paint _groundPaint;
  late final ui.Paint _gridPaint;

  // ---- notifikasi untuk HUD Flutter
  final scoreN = ValueNotifier<int>(0);
  final livesN = ValueNotifier<int>(3);
  final levelN = ValueNotifier<int>(1);
  final comboN = ValueNotifier<int>(0);
  final altN = ValueNotifier<double>(0);
  final stateN = ValueNotifier<PlayState>(PlayState.playing);

  // ---- pemetaan cm -> piksel
  double get _groundY => size.y - 24;
  double get _fieldTop => 78;
  double get maxAltCm => profile.maxReachCm;
  double get _cmToPx => (_groundY - _fieldTop) / maxAltCm;
  double get cmPerPixel => 1 / _cmToPx;
  double get _tol => profile.toleranceCm;
  double altToY(double cm) => _groundY - cm * _cmToPx;

  @override
  Future<void> onLoad() async {
    phoneAltCm = profile.chestCm;
    altN.value = phoneAltCm;

    // Paint di-cache — hindari alokasi shader di tiap frame
    // (penting untuk device lawas seperti iPhone 7 / A10).
    _skyPaint = ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset(0, 0),
        ui.Offset(0, size.y),
        const [
          ui.Color(0xFF0B2E4F),
          ui.Color(0xFF1B6CA8),
          ui.Color(0xFF7EC8E3),
        ],
      );
    _groundPaint = ui.Paint()..color = const ui.Color(0xFF1F7A3D);
    _gridPaint = ui.Paint()
      ..color = const ui.Color(0x22FFFFFF)
      ..strokeWidth = 1;

    final style = TextPaint(
      style: const TextStyle(
          fontSize: 11, color: Color(0xB3FFFFFF), fontWeight: FontWeight.w600),
    );
    for (int cm = 50; cm <= maxAltCm.toInt(); cm += 50) {
      add(TextComponent(
        text: '$cm cm',
        textRenderer: style,
        position: Vector2(10, altToY(cm.toDouble()) - 7),
        priority: 1,
      ));
    }
  }

  // ================= UPDATE =================
  @override
  void update(double dt) {
    super.update(dt);
    // clamp lonjakan dt (jank) agar gerakan tetap adil di device lawas
    dt = math.min(dt, 1 / 20);
    if (playState != PlayState.playing) return;

    // combo kedaluwarsa
    if (_comboTimer > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0 && combo > 0) {
        combo = 0;
        comboN.value = 0;
      }
    }

    // spawn balon
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      final maxConcurrent = batterySaver
          ? math.min(1 + level ~/ 3, 2)
          : math.min(1 + level ~/ 2, 4);
      if (children.whereType<Balloon>().length < maxConcurrent) {
        _spawnBalloon();
      }
      _spawnTimer = math.max(0.9, 2.0 - level * 0.1) *
          (0.8 + _rng.nextDouble() * 0.4) *
          (batterySaver ? 1.3 : 1.0);
    }

    // cek kecocokan ketinggian ponsel vs balon
    for (final b in children.whereType<Balloon>().toList()) {
      b.position.y = altToY(b.altitudeCm) - b.radius;
      final dist = (b.altitudeCm - phoneAltCm).abs();
      if (dist <= _tol) {
        b.holdProgress = (b.holdProgress + dt / 0.3).clamp(0.0, 1.0).toDouble();
      } else {
        b.holdProgress = (b.holdProgress - dt * 2).clamp(0.0, 1.0).toDouble();
      }
      if (b.holdProgress >= 1.0) {
        _pop(b);
      } else if (b.x < -90 || b.x > size.x + 90) {
        _escape(b);
      }
    }
  }

  void _spawnBalloon() {
    final fromLeft = _rng.nextBool();
    final speed =
        (55 + level * 9).clamp(55.0, 150.0) * (0.85 + _rng.nextDouble() * 0.3);
    final alt = profile.minBalloonCm +
        _rng.nextDouble() * (profile.maxBalloonCm - profile.minBalloonCm);
    final golden = _rng.nextDouble() < 0.12;
    final b = Balloon(
      altitudeCm: alt,
      vx: fromLeft ? speed : -speed,
      minAltCm: profile.minBalloonCm,
      maxAltCm: profile.maxBalloonCm,
      golden: golden,
      bobSpeed: batterySaver ? 4 : 6,
    );
    b.position = Vector2(
      fromLeft ? -80 : size.x + 80,
      altToY(alt) - b.radius,
    );
    add(b);
  }

  void _pop(Balloon b) {
    final base = b.golden ? 30 : 10;
    score += base + level * 2 + combo * 2;
    combo += 1;
    _comboTimer = 4;
    pops += 1;
    final newLevel = 1 + pops ~/ 8;
    if (newLevel != level) level = newLevel;

    add(PopEffect(
      position: ui.Offset(b.x + b.size.x / 2, altToY(b.altitudeCm)),
      golden: b.golden,
      light: batterySaver,
    ));
    b.removeFromParent();

    scoreN.value = score;
    comboN.value = combo;
    levelN.value = level;
  }

  void _escape(Balloon b) {
    b.removeFromParent();
    lives -= 1;
    combo = 0;
    livesN.value = lives;
    comboN.value = 0;
    if (lives <= 0) _gameOver();
  }

  void _gameOver() {
    playState = PlayState.over;
    stateN.value = PlayState.over;
    onGameOver?.call(score);
    pauseEngine();
  }

  void restart() {
    for (final b in children.whereType<Balloon>().toList()) {
      b.removeFromParent();
    }
    for (final e in children.whereType<PopEffect>().toList()) {
      e.removeFromParent();
    }
    score = 0;
    lives = 3;
    level = 1;
    combo = 0;
    pops = 0;
    _comboTimer = 0;
    _spawnTimer = 0.8;
    playState = PlayState.playing;
    scoreN.value = 0;
    livesN.value = 3;
    levelN.value = 1;
    comboN.value = 0;
    stateN.value = PlayState.playing;
    resumeEngine();
  }

  // ================= INPUT =================
  /// Dari sensor barometer: perubahan ketinggian (cm) sejak kalibrasi.
  void setPhoneDeltaCm(double deltaCm) {
    phoneAltCm =
        (profile.chestCm + deltaCm).clamp(-10.0, maxAltCm + 40).toDouble();
    altN.value = phoneAltCm;
  }

  /// Mode sentuh: geser jari untuk menggerakkan garis.
  void nudgePhoneCm(double dcm) {
    phoneAltCm = (phoneAltCm + dcm).clamp(0.0, maxAltCm + 20).toDouble();
    altN.value = phoneAltCm;
  }

  // ================= RENDER =================
  @override
  void render(ui.Canvas canvas) {
    if (size.y > 0) _drawBackground(canvas);
    super.render(canvas); // balon, efek, label
    if (size.y > 0) _drawPlayerBand(canvas);
  }

  void _drawBackground(ui.Canvas canvas) {
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, size.x, size.y), _skyPaint);

    // tanah
    canvas.drawRect(
      ui.Rect.fromLTWH(0, _groundY, size.x, size.y - _groundY),
      _groundPaint,
    );

    // garis bantu tiap 50 cm
    for (int cm = 50; cm <= maxAltCm.toInt(); cm += 50) {
      final y = altToY(cm.toDouble());
      canvas.drawLine(ui.Offset(0, y), ui.Offset(size.x, y), _gridPaint);
    }
  }

  void _drawPlayerBand(ui.Canvas canvas) {
    final y = altToY(phoneAltCm);
    final bandH = _tol * 2 * _cmToPx;

    // zona toleransi
    canvas.drawRect(
      ui.Rect.fromLTWH(0, y - bandH / 2, size.x, bandH),
      ui.Paint()..color = const ui.Color(0x1A2ECC71),
    );

    // apakah ada balon dalam zona?
    final anyIn = children
        .whereType<Balloon>()
        .any((b) => (b.altitudeCm - phoneAltCm).abs() <= _tol);

    // garis putus-putus posisi ponsel
    final paint = ui.Paint()
      ..color = anyIn ? const ui.Color(0xFF2ECC71) : const ui.Color(0x88FFFFFF)
      ..strokeWidth = anyIn ? 3.0 : 2.0;
    const dash = 14.0;
    const gap = 10.0;
    double x = 0;
    while (x < size.x) {
      canvas.drawLine(
        ui.Offset(x, y),
        ui.Offset(math.min(x + dash, size.x), y),
        paint,
      );
      x += dash + gap;
    }

    // penanda ponsel di sisi kanan
    final marker = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
          center: ui.Offset(size.x - 16, y), width: 18, height: 30),
      const ui.Radius.circular(5),
    );
    canvas.drawRRect(
      marker,
      ui.Paint()
        ..color = anyIn ? const ui.Color(0xFF2ECC71) : const ui.Color(0xCCFFFFFF),
    );
  }
}

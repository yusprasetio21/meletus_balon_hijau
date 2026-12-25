import 'dart:async' as dasync;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/material.dart' show Color, FontWeight, TextStyle;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart' show WidgetsBinding;

import '../models/player_profile.dart';
import 'balloon.dart';
import 'pop_effect.dart';

enum GameMode { barometer, demo }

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

  // ---- guncangan layar + flash merah saat kena bom
  double _shakeT = 0;
  static const double _shakeDur = 0.5;
  final double _shakeMag = 16;
  double _flashT = 0;
  static const double _flashDur = 0.3;

  // ---- fase "mati": tunda kartu Game Over sampai animasi boom selesai
  bool _dying = false;
  dasync.Timer? _overTimer;
  static const Duration _overDelay = Duration(milliseconds: 2500);

  // ---- notifikasi untuk HUD Flutter
  final scoreN = ValueNotifier<int>(0);
  final livesN = ValueNotifier<int>(3);
  final levelN = ValueNotifier<int>(1);
  final comboN = ValueNotifier<int>(0);
  final altN = ValueNotifier<double>(0);
  final tiltN = ValueNotifier<double>(0);
  final stateN = ValueNotifier<PlayState>(PlayState.playing);

  // ---- pemetaan cm -> piksel
  double get _groundY => size.y - 24;
  double get _fieldTop => 78;
  double get maxAltCm => profile.maxReachCm;
  double get _cmToPx => (_groundY - _fieldTop) / maxAltCm;
  double get cmPerPixel => 1 / _cmToPx;
  double get _tol => profile.toleranceCm;

  /// Aim horizontal dari sensor kemiringan: -1 (kiri) .. +1 (kanan).
  /// Crosshair bergerak melintasi layar mengikuti miringnya badan.
  double tiltX = 0;
  double get phoneX => size.x / 2 + tiltX * size.x * 0.42;
  double get _xTolPx => math.min(60.0, size.x * 0.11);
  double altToY(double cm) => _groundY - cm * _cmToPx;

  @override
  Future<void> onLoad() async {
    phoneAltCm = profile.chestCm;
    // onLoad dijalankan GameWidget di TENGAH fase build; set notifier langsung
    // akan mem-markNeedsBuild ValueListenableBuilder HUD saat build -> exception.
    // Tunda sampai frame pertama selesai.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      altN.value = phoneAltCm;
    });

    // Paint di-cache — hindari alokasi shader di tiap frame
    // (penting untuk device lawas seperti iPhone 7 / A10).
    _skyPaint = ui.Paint()
      ..shader = ui.Gradient.linear(
        const ui.Offset(0, 0),
        ui.Offset(0, size.y),
        const [
          ui.Color(0xFF0B2E4F),
          ui.Color(0xFF1B6CA8),
          ui.Color(0xFF7EC8E3),
        ],
        const [0.0, 0.55, 1.0], // stops wajib jika warna > 2 (Impeller)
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

    // decay guncangan & flash bom
    if (_shakeT > 0) _shakeT = math.max(0, _shakeT - dt);
    if (_flashT > 0) _flashT = math.max(0, _flashT - dt);

    // fase "mati": tanpa spawn/pop/skor baru — biarkan balon tersisa
    // melayang keluar & animasi boom selesai dulu sebelum Game Over
    if (_dying) {
      for (final b in children.whereType<Balloon>().toList()) {
        b.position.y = altToY(b.altitudeCm) - b.radius;
        if (b.x < -90 || b.x > size.x + 90) b.removeFromParent();
      }
      return;
    }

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
      final dx = (b.x + b.size.x / 2 - phoneX).abs();
      final aligned =
          dist <= _tol && dx <= _xTolPx + b.radius * 0.4;
      if (aligned) {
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
    final golden = _rng.nextDouble() < 0.10;
    final roll = _rng.nextDouble();
    final danger = roll < 0.15; // ~15% balon bom
    final b = Balloon(
      altitudeCm: alt,
      vx: fromLeft ? speed : -speed,
      minAltCm: profile.minBalloonCm,
      maxAltCm: profile.maxBalloonCm,
      golden: golden,
      danger: danger,
      bobSpeed: batterySaver ? 4 : 6,
    );
    b.position = Vector2(
      fromLeft ? -80 : size.x + 80,
      altToY(alt) - b.radius,
    );
    add(b);
  }

  void _pop(Balloon b) {
    if (_dying) return;
    if (b.danger) {
      _boom(b);
      return;
    }
    // getar: balon emas = lebih kuat
    b.golden ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
    final base = b.golden ? 30 : 10;
    score += base + level * 2 + combo * 2;
    combo += 1;
    _comboTimer = 4;
    pops += 1;
    final newLevel = 1 + pops ~/ 8;
    if (newLevel != level) level = newLevel;

    add(PopEffect(
      center: ui.Offset(b.x + b.size.x / 2, altToY(b.altitudeCm)),
      golden: b.golden,
      light: batterySaver,
    ));
    b.removeFromParent();

    scoreN.value = score;
    comboN.value = combo;
    levelN.value = level;
  }

  /// Kena bom! Ledakan meriah + guncangan layar + flash merah +
  /// kehilangan 1 nyawa + combo reset. 3x kena boom = game over.
  void _boom(Balloon b) {
    HapticFeedback.vibrate(); // getar paling keras untuk ledakan
    add(BoomEffect(
      center: ui.Offset(b.x + b.size.x / 2, altToY(b.altitudeCm)),
      light: batterySaver,
    ));
    _shakeT = _shakeDur;
    _flashT = _flashDur;
    b.removeFromParent();
    lives -= 1;
    combo = 0;
    livesN.value = lives;
    comboN.value = 0;
    if (lives <= 0) _gameOver();
  }

  void _escape(Balloon b) {
    b.removeFromParent();
    if (_dying) return; // fase mati: lolos tanpa penalti apa pun
    // bom yang lolos = aman (bagus, kamu berhasil menghindar!) -> tanpa penalti
    if (b.danger) return;
    lives -= 1;
    combo = 0;
    livesN.value = lives;
    comboN.value = 0;
    if (lives <= 0) _gameOver();
  }

  void _gameOver() {
    if (_dying) return; // sudah menunggu kartu Game Over
    _dying = true;
    // kasih waktu animasi boom + guncangan layar selesai dulu (~2.5 dtk)
    // sebelum kartu Game Over / Main Lagi muncul
    _overTimer?.cancel();
    _overTimer = dasync.Timer(_overDelay, () {
      _overTimer = null;
      playState = PlayState.over;
      stateN.value = PlayState.over;
      onGameOver?.call(score);
      pauseEngine();
    });
  }

  void restart() {
    _overTimer?.cancel();
    _overTimer = null;
    _dying = false;
    for (final b in children.whereType<Balloon>().toList()) {
      b.removeFromParent();
    }
    for (final e in children.whereType<PopEffect>().toList()) {
      e.removeFromParent();
    }
    for (final e in children.whereType<BoomEffect>().toList()) {
      e.removeFromParent();
    }
    score = 0;
    lives = 3;
    level = 1;
    combo = 0;
    pops = 0;
    _comboTimer = 0;
    _spawnTimer = 0.8;
    _shakeT = 0;
    _flashT = 0;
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

  /// Mode demo (debug/simulator): geser jari untuk menggerakkan garis.
  void nudgePhoneCm(double dcm) {
    phoneAltCm = (phoneAltCm + dcm).clamp(0.0, maxAltCm + 20).toDouble();
    altN.value = phoneAltCm;
  }

  /// Kemiringan badan/ponsel kiri-kanan (dari accelerometer, sudah difilter).
  void setTiltX(double t) {
    tiltX = t.clamp(-1.0, 1.0);
    tiltN.value = tiltX;
  }

  // ================= RENDER =================
  @override
  void render(ui.Canvas canvas) {
    // background statis (tidak ikut guncang -> tidak ada celah di tepi)
    if (size.y > 0) _drawBackground(canvas);
    if (size.y > 0) {
      canvas.save();
      // guncangan layar saat kena bom (acak & meluruh)
      if (_shakeT > 0) {
        final m = _shakeMag * (_shakeT / _shakeDur);
        canvas.translate(
          _rng.nextDouble() * 2 * m - m,
          _rng.nextDouble() * 2 * m - m,
        );
      }
      super.render(canvas); // balon, efek, label (berguncang)
      canvas.restore();
    }
    if (size.y > 0) {
      _drawPlayerBand(canvas);
      // flash merah sesaat saat bom meledak
      if (_flashT > 0) {
        canvas.drawRect(
          ui.Rect.fromLTWH(0, 0, size.x, size.y),
          ui.Paint()
            ..color = const ui.Color(0xFFFF3B30)
                .withOpacity(0.30 * (_flashT / _flashDur)),
        );
      }
    }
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
    final mx = phoneX;

    // zona toleransi ketinggian (panduan, selebar layar)
    canvas.drawRect(
      ui.Rect.fromLTWH(0, y - bandH / 2, size.x, bandH),
      ui.Paint()..color = const ui.Color(0x1A2ECC71),
    );

    // status bidik: sejajar tinggi saja, atau tinggi + horizontal
    bool altIn = false;
    bool fullyIn = false;
    for (final b in children.whereType<Balloon>()) {
      final aOk = (b.altitudeCm - phoneAltCm).abs() <= _tol;
      final xOk = (b.x + b.size.x / 2 - mx).abs() <= _xTolPx + b.radius * 0.4;
      if (aOk) altIn = true;
      if (aOk && xOk) fullyIn = true;
    }

    // garis putus-putus ketinggian ponsel
    final dashPaint = ui.Paint()
      ..color = altIn ? const ui.Color(0xFF2ECC71) : const ui.Color(0x66FFFFFF)
      ..strokeWidth = altIn ? 3.0 : 2.0;
    const dash = 14.0;
    const gap = 10.0;
    double x = 0;
    while (x < size.x) {
      canvas.drawLine(
        ui.Offset(x, y),
        ui.Offset(math.min(x + dash, size.x), y),
        dashPaint,
      );
      x += dash + gap;
    }

    // crosshair aim horizontal — gerakkan dengan miringkan badan kiri/kanan!
    final c = fullyIn ? const ui.Color(0xFF2ECC71) : const ui.Color(0xCCFFFFFF);
    canvas.drawCircle(
      ui.Offset(mx, y),
      26,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = fullyIn ? 4.0 : 3.0
        ..color = c,
    );
    canvas.drawCircle(ui.Offset(mx, y), 5, ui.Paint()..color = c);
  }
}

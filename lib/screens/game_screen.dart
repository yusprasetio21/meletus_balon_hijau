import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../game/balloon_game.dart';
import '../models/player_profile.dart';
import '../services/barometer_service.dart';
import '../services/motion_service.dart';
import '../services/profile_service.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.profile, required this.mode});

  final PlayerProfile profile;
  final GameMode mode;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final BalloonGame game;
  StreamSubscription<double>? _sub;
  StreamSubscription<double>? _tiltSub;
  int best = 0;
  int bestAtStart = 0;
  bool paused = false;
  bool batterySaver = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    game = BalloonGame(
      profile: widget.profile,
      mode: widget.mode,
      onGameOver: _onGameOver,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ProfileService.loadBatterySaver().then((v) {
        if (!mounted) return;
        setState(() => batterySaver = v);
        game.batterySaver = v;
        // hemat: wakelock tidak dinyalakan → layar boleh tidur
        if (!v) WakelockPlus.enable();
      });
      ProfileService.loadBest().then((v) {
        if (!mounted) return;
        setState(() {
          best = v;
          bestAtStart = v;
        });
      });
    });
    if (widget.mode == GameMode.barometer) {
      final svc = BarometerService.instance;
      svc.start();
      if (!svc.calibrated) svc.calibrate();
      _sub = svc.deltas.listen(game.setPhoneDeltaCm);
      // aim horizontal dari kemiringan badan (accelerometer)
      final motion = MotionService.instance;
      motion.start();
      _tiltSub = motion.tilt.listen(game.setTiltX);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        widget.mode == GameMode.barometer) {
      // Tekanan udara bisa bergeser saat app di background (cuaca/lantai) —
      // penting untuk akurasi di device lawas.
      BarometerService.instance.calibrate();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Kembali dari background — dikalibrasi ulang otomatis.'),
        duration: Duration(seconds: 2),
      ));
    }
  }

  void _onGameOver(int score) {
    ProfileService.saveBestIfHigher(score).then((b) {
      if (mounted) setState(() => best = b);
    });
  }

  void _recenter() {
    BarometerService.instance.calibrate();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Dikalibrasi ulang. Pegang ponsel sejajar dada ya!'),
      duration: Duration(seconds: 2),
    ));
  }

  void _togglePause() {
    setState(() {
      paused = !paused;
      if (paused) {
        game.pauseEngine();
      } else {
        game.resumeEngine();
      }
    });
  }

  void _toggleBattery() {
    setState(() {
      batterySaver = !batterySaver;
      game.batterySaver = batterySaver;
      if (batterySaver) {
        WakelockPlus.disable(); // layar boleh tidur = hemat terbesar
      } else {
        WakelockPlus.enable();
      }
    });
    ProfileService.saveBatterySaver(batterySaver);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(batterySaver
          ? '🔋 Mode hemat AKTIF: render lebih ringan, layar boleh tidur.'
          : 'Mode hemat NONAKTIF: layar tetap menyala saat bermain.'),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _tiltSub?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final barometer = widget.mode == GameMode.barometer;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B2E4F), Color(0xFF0E1B2A)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _gameArea(barometer),
                    ValueListenableBuilder<PlayState>(
                      valueListenable: game.stateN,
                      builder: (context, st, _) {
                        if (st != PlayState.over) {
                          return const SizedBox.shrink();
                        }
                        return _gameOverCard();
                      },
                    ),
                  ],
                ),
              ),
              _bottomBar(barometer),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gameArea(bool barometer) {
    Widget w = GameWidget(game: game);
    if (widget.mode == GameMode.demo) {
      // HANYA untuk debug/simulator: drag menggantikan barometer + tilt.
      w = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (d) =>
            game.nudgePhoneCm(-d.delta.dy * game.cmPerPixel),
        onHorizontalDragUpdate: (d) =>
            game.setTiltX(game.tiltX + d.delta.dx / (game.size.x * 0.42)),
        child: w,
      );
    }
    return w;
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          _pill('📏 ${widget.profile.heightCm.toInt()} cm'),
          const SizedBox(width: 8),
          ValueListenableBuilder<int>(
            valueListenable: game.scoreN,
            builder: (_, v, __) => _pill('⭐ $v'),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<int>(
            valueListenable: game.levelN,
            builder: (_, v, __) => _pill('Lv $v'),
          ),
          const Spacer(),
          ValueListenableBuilder<int>(
            valueListenable: game.comboN,
            builder: (_, v, __) =>
                v >= 2 ? _pill('🔥 x$v') : const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<int>(
            valueListenable: game.livesN,
            builder: (_, v, __) => _pill('❤️' * v),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(bool barometer) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Row(
        children: [
          ValueListenableBuilder<double>(
            valueListenable: game.altN,
            builder: (_, v, __) => _pill('📱 ${v.round()} cm'),
          ),
          const Spacer(),
          if (barometer) ...[
            ValueListenableBuilder<double>(
              valueListenable: game.tiltN,
              builder: (_, v, __) =>
                  _pill('↔ ${v >= 0 ? '+' : ''}${(v * 100).round()}%'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _recenter,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              child: const Text('🎯 Recenter'),
            ),
          ] else
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Text('Demo: geser ↑↓ & ←→',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          IconButton(
            onPressed: _toggleBattery,
            tooltip: 'Mode hemat baterai',
            icon: Icon(
              batterySaver ? Icons.battery_saver : Icons.battery_full,
              color: batterySaver ? const Color(0xFF2ECC71) : Colors.white,
            ),
          ),
          IconButton(
            onPressed: _togglePause,
            icon: Icon(paused ? Icons.play_arrow : Icons.pause,
                color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13)),
      );

  Widget _gameOverCard() {
    final score = game.scoreN.value;
    final isRecord = score > bestAtStart && score > 0;
    return Center(
      child: Card(
        color: const Color(0xFF12253B),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('💥 Game Over',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Skor: $score',
                  style: const TextStyle(color: Colors.white, fontSize: 17)),
              Text('Rekor: $best',
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
              if (isRecord)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('🎉 Rekor baru!',
                      style: TextStyle(
                          color: Color(0xFF2ECC71),
                          fontWeight: FontWeight.w700)),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: () => game.restart(),
                    child: const Text('Main Lagi'),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white),
                    child: const Text('Menu'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

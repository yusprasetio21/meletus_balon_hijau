import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../game/balloon_game.dart' show GameMode;
import '../models/player_profile.dart';
import '../services/barometer_service.dart';
import '../widgets/green_balloon_icon.dart';
import 'game_screen.dart';

class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key, required this.profile});

  final PlayerProfile profile;

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  StreamSubscription<double>? _dsub;
  StreamSubscription<double>? _psub;
  double? _pressure;
  double? _delta;
  bool? sensorAvailable; // null = masih memeriksa
  bool calibrated = false;

  @override
  void initState() {
    super.initState();
    final svc = BarometerService.instance;
    svc.start();
    _psub = svc.pressures.listen((p) {
      if (mounted) setState(() => _pressure = p);
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => sensorAvailable = BarometerService.instance.sensorAvailable);
    });
  }

  void _calibrate() {
    final svc = BarometerService.instance;
    svc.calibrate();
    _dsub ??= svc.deltas.listen((d) {
      if (mounted) setState(() => _delta = d);
    });
    setState(() => calibrated = true);
  }

  void _start(GameMode mode) {
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => GameScreen(profile: widget.profile, mode: mode),
    ));
  }

  @override
  void dispose() {
    _psub?.cancel();
    _dsub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1B2A),
      appBar: AppBar(
        title: const Text('Kalibrasi'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tinggi badan: ${widget.profile.heightCm.toInt()} cm\n'
                'Balon muncul di ${widget.profile.minBalloonCm.toInt()}–${widget.profile.maxBalloonCm.toInt()} cm dari tanah.',
                style: const TextStyle(color: Colors.white70, height: 1.5),
              ),
              const SizedBox(height: 12),
              _statusChip(),
              const SizedBox(height: 16),
              if (!calibrated) ...[
                const Text(
                  '1️⃣ Berdiri tegak\n'
                  '2️⃣ Pegang ponsel di depan DADA\n'
                  '3️⃣ Tekan tombol Kalibrasi',
                  style: TextStyle(
                      color: Colors.white, fontSize: 16, height: 1.7),
                ),
                const Spacer(),
                Text(
                  _pressure == null
                      ? 'Membaca sensor…'
                      : 'Tekanan: ${_pressure!.toStringAsFixed(1)} hPa',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _pressure == null ? null : _calibrate,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2ECC71),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('🎯 KALIBRASI',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
              ] else ...[
                const Text('Uji gerakan dulu:',
                    style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 6),
                const Text(
                  '⬆️ Angkat ponsel lebih tinggi → angka naik\n'
                  '⬇️ Turunkan ponsel → angka turun',
                  style: TextStyle(color: Colors.white70, height: 1.6),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    '${_delta?.round() ?? 0} cm',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      color: (_delta ?? 0).abs() <= widget.profile.toleranceCm
                          ? const Color(0xFF2ECC71)
                          : Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text('zona hijau = dekat ketinggian kalibrasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
                const Spacer(),
                if (sensorAvailable == true)
                  FilledButton(
                    onPressed: () => _start(GameMode.barometer),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2ECC71),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GreenBalloonIcon(size: 24),
                        SizedBox(width: 10),
                        Text('MULAI MAIN (Barometer)',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  )
                else if (sensorAvailable == false)
                  const Text(
                    '⚠️ Device ini tidak punya sensor barometer.\n'
                    'Main di iPhone 7+ / Android dengan barometer ya!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFFFA726), height: 1.5),
                  ),
              ],
              if (kDebugMode) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => _start(GameMode.demo),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('🎛️ Mode Demo — khusus debug/simulator'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip() {
    final s = sensorAvailable;
    late final String text;
    late final Color color;
    if (s == null) {
      text = 'Memeriksa sensor barometer…';
      color = Colors.white38;
    } else if (s) {
      text = '✅ Sensor barometer terdeteksi';
      color = const Color(0xFF2ECC71);
    } else {
      text = '⚠️ Barometer tidak ditemukan';
      color = const Color(0xFFFFA726);
    }
    return Text(text,
        style: TextStyle(color: color, fontWeight: FontWeight.w600));
  }
}

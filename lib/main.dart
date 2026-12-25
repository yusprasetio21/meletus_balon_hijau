import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import 'game/balloon_game.dart' show GameMode;
import 'models/player_profile.dart';
import 'screens/calibration_screen.dart';
import 'screens/game_screen.dart';
import 'screens/height_input_screen.dart';
import 'services/profile_service.dart';

/// Jalankan dengan `--dart-define=AUTO_DEMO=true` untuk langsung masuk
/// mode demo (khusus pengujian di simulator, hanya aktif saat debug).
const _autoDemo = bool.fromEnvironment('AUTO_DEMO');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BaroBalonApp());
}

class BaroBalonApp extends StatelessWidget {
  const BaroBalonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BaroBalon',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2ECC71)),
        scaffoldBackgroundColor: const Color(0xFF0E1B2A),
      ),
      home: const RootGate(),
    );
  }
}

class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final profile = await ProfileService.loadProfile();
    if (!mounted) return;
    if (_autoDemo && kDebugMode) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => GameScreen(
          profile: profile ?? PlayerProfile(heightCm: 165),
          mode: GameMode.demo,
        ),
      ));
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => profile == null
          ? const HeightInputScreen()
          : CalibrationScreen(profile: profile),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0E1B2A),
      body: Center(child: CircularProgressIndicator(color: Color(0xFF2ECC71))),
    );
  }
}

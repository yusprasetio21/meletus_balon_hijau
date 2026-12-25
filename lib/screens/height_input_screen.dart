import 'package:flutter/material.dart';

import '../models/player_profile.dart';
import '../services/profile_service.dart';
import '../widgets/green_balloon_icon.dart';
import 'calibration_screen.dart';

class HeightInputScreen extends StatefulWidget {
  const HeightInputScreen({super.key});

  @override
  State<HeightInputScreen> createState() => _HeightInputScreenState();
}

class _HeightInputScreenState extends State<HeightInputScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final v = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    if (v == null || v < 100 || v > 250) {
      setState(() => _error = 'Masukkan tinggi badan 100–250 cm');
      return;
    }
    final profile = PlayerProfile(heightCm: v);
    ProfileService.saveProfile(profile).then((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => CalibrationScreen(profile: profile),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1B2A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const GreenBalloonIcon(size: 110),
                const SizedBox(height: 8),
                const Text('BaroBalon',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                const Text(
                  'Letuskan balon hijau dengan GERAKAN TUBUH!\n'
                  'Sensor barometer mengukur seberapa tinggi kamu mengangkat ponsel.\n\n'
                  '• Balon muncul di ketinggian 30 cm s/d tinggi badanmu + 15 cm\n'
                  '• Angkat ponsel / lompat untuk balon tinggi\n'
                  '• Jongkok untuk balon yang rendah\n'
                  '• Miringkan badan kiri-kanan untuk membidik (aim) balon\n'
                  '• Hati-hati balon BOM hitam 💣 — kena boom 3x = game over!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, height: 1.5),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    hintText: 'Tinggi badan (cm)',
                    hintStyle: const TextStyle(color: Colors.white38),
                    errorText: _error,
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.06),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [150, 160, 170, 180, 190]
                      .map((cm) => ActionChip(
                            label: Text('$cm'),
                            backgroundColor: Colors.white.withOpacity(0.08),
                            labelStyle: const TextStyle(color: Colors.white),
                            onPressed: () => _controller.text = '$cm',
                          ))
                      .toList(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2ECC71),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 16),
                  ),
                  child: const Text('Lanjut ➜',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

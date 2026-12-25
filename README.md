# 🎈 meletus_balon_hijau (BaroBalon)

[![CI](https://github.com/yusprasetio21/meletus_balon_hijau/actions/workflows/ci.yml/badge.svg)](https://github.com/yusprasetio21/meletus_balon_hijau/actions/workflows/ci.yml)

Exergame Flutter + Flame: **letuskan balon hijau dengan gerakan tubuh** — dideteksi **sensor barometer** ponsel.

- Input tinggi badan → kalibrasi barometer → balon terbang di **30 cm s/d tinggi badan + 15 cm**
- **Angkat ponsel / lompat** untuk balon tinggi, **jongkok** untuk balon rendah → 💥 pecah!
- Target device lawas: **iOS 15 (iPhone 7)** ke atas & **Android 5.0 (minSdk 21)** ke atas
- 🔋 Mode hemat baterai + 🖐️ Mode Sentuh (fallback untuk device tanpa barometer)

Panduan lengkap (setup, izin iOS, target device lawas): **[SETUP.md](SETUP.md)**

## Jalankan cepat

```bash
flutter create . --project-name balloon_barometer --platforms android,ios --org com.barobalon.game
flutter pub get
flutter run --release   # di perangkat fisik
```

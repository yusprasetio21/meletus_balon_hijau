# 🎈 BaroBalon — Exergame Flutter + Flame

Game pop balon hijau untuk **iOS & Android** yang memaksa pemain **bergerak (olahraga)**:
balon melayang pada ketinggian tertentu, dan pemain harus **mengangkat / menurunkan ponsel**
(dideteksi **sensor barometer**) untuk menyamai ketinggian balon hingga pecah.

> **Target perangkat lawas** ✅ — dioptimalkan untuk **iPhone 7 (iOS 15)** ke atas dan
> **Android 5.0 (minSdk 21)** ke atas. iPhone 7 punya sensor barometer
> (semua iPhone sejak iPhone 6 sudah ada barometer).

## Konsep

1. **Input tinggi badan** (100–250 cm).
2. **Kalibrasi**: berdiri tegak, pegang ponsel sejajar dada → tekanan udara disimpan sebagai titik nol.
3. **Main**: balon hijau terbang di ketinggian **30 cm s/d tinggi badan + 15 cm**
   (tidak berlebihan di atas tinggi badan ✅).
   - Angkat ponsel / lompat → barometer mendeteksi kenaikan tekanan → garis pemain naik.
   - Jongkok / turunkan ponsel → garis turun.
   - Selaraskan garis dengan balon selama **0,3 detik** → balon **PECAH** 💥 (+skor, combo).
4. Balon lolos keluar layar → kehilangan ❤️ (3 hati). Level naik tiap 8 balon: lebih cepat & lebih banyak.
5. Balon emas (jarang) = skor bonus. Balon naik-turun pelan agar pemain terus bergerak.
6. Saat app kembali dari background → **kalibrasi ulang otomatis** (tekanan bisa bergeser).

> Catatan sensor: barometer ponsel sensitif ~8 cm per 1 hPa. Toleransi pecah ±18–28 cm
> (otomatis mengikuti tinggi badan) supaya tetap adil di berbagai perangkat, termasuk
> sensor lawas yang pembacaannya lebih berisik.

## Cara Menjalankan

```bash
# 1. Buat scaffold platform (folder ini sudah berisi lib/ & pubspec.yaml)
cd balloon_barometer
flutter create . --project-name balloon_barometer --platforms android,ios --org com.barobalon.game

# 2. Install dependency
flutter pub get

# 3. Jalankan di perangkat FISIK (wajib untuk barometer)
flutter run --release
```

## ⚙️ Setup Perangkat Lawas (iPhone 7 / iOS 15)

Setelah `flutter create`, set deployment target:

1. Buka `ios/Runner.xcworkspace` di Xcode → target **Runner** → tab **General** →
   **Minimum Deployments** → pilih **iOS 15.0** (iPhone 7 mentok di iOS 15.8, jadi 15.0 pas).
2. Edit `ios/Podfile`, ubah baris platform:
   ```ruby
   platform :ios, '15.0'
   ```
3. Install pods:
   ```bash
   cd ios && pod install && cd ..
   ```
4. **Signing gratis**: pakai Apple ID biasa (Personal Team) di Xcode → Signing & Capabilities.
   Cukup untuk pasang di device sendiri (masa berlaku 7 hari, tinggal build ulang).
5. Jalankan ke iPhone 7:
   ```bash
   flutter run --release -d <id-iphone-7>
   ```

**Performa di A10 Fusion (iPhone 7):** game sengaja dibuat ringan — tanpa blur/shader berat,
efek partikel minim (6 pecahan), tanpa aset gambar besar (semua digambar via canvas).
Seharusnya stabil 60 fps.

### Android lawas
- Di `android/app/build.gradle` pastikan `minSdk = 21` (Android 5.0, ±2014).
- Device Android lama umumnya **tidak punya barometer** → game otomatis menawarkan
  **Mode Sentuh** (drag jari) di layar kalibrasi.

## iOS — izin motion (wajib)
Tambahkan di `ios/Runner/Info.plist`:

```xml
<key>NSMotionUsageDescription</key>
<string>Tekanan udara &amp; gerakan dipakai untuk mendeteksi ketinggian ponsel saat memecahkan balon.</string>
```

## Fallback: Mode Sentuh
Emulator / HP tanpa barometer? Pilih **"Mode Sentuh"** di layar kalibrasi —
garis ketinggian digeser dengan drag jari (berguna untuk testing).

## Struktur

```
lib/
├── main.dart                        # entry + routing
├── models/player_profile.dart       # tinggi badan → rentang balon & toleransi
├── services/
│   ├── barometer_service.dart       # tekanan → perubahan ketinggian (cm), filter + kalibrasi
│   └── profile_service.dart         # simpan tinggi badan & rekor (shared_preferences)
├── game/
│   ├── balloon_game.dart            # FlameGame: spawn, skor, level, garis pemain
│   ├── balloon.dart                 # komponen balon (render + gerak)
│   └── pop_effect.dart              # animasi letusan
└── screens/
    ├── height_input_screen.dart     # input tinggi badan
    ├── calibration_screen.dart      # kalibrasi + pilih mode (barometer/sentuh)
    └── game_screen.dart             # HUD + GameWidget + game over + rekalibrasi otomatis
```

## Tips
- Tombol **🎯 Recenter** = kalibrasi ulang kapan saja (pegang ponsel sejajar dada).
- **🔋 Mode Hemat Baterai** (tombol kanan-bawah): beban render lebih ringan
  (maks 2 balon, efek letusan minimal, animasi pelan) + wakelock off sehingga
  layar boleh tidur. Preferensi tersimpan otomatis.
- Layar dijaga tetap menyala saat bermain (wakelock).
- Untuk balon setinggi kepala: angkat tangan penuh atau lompat kecil — itu porsi olahraganya! 💪

# QURANLY

**ONE JUZ. ONE DAY. ONE COMPLETE QURAN.**

Designed & Developed by NUCK DESIGN.

Aplikasi Android (Flutter + Kotlin) gratis, tanpa iklan, tanpa akun. Android 8.0+.

## Memasang APK
1. Buka tab **Actions** di GitHub, pilih run terbaru yang hijau, unduh artifact `quranly-release`.
2. Salin `quranly-1.0.0.apk` ke ponsel, buka, izinkan "Install unknown apps".
3. Di aplikasi: atur lokasi, nyalakan Azan, lalu izinkan **notifikasi** dan **alarm tepat waktu**.
4. Uji dengan "Tes alarm 1 menit" sambil layar terkunci.

APK ditandatangani dengan debug key runner; versi baru mungkin perlu uninstall dulu (cadangkan data lewat Profil).
Untuk rilis ke Play Store, buat keystore sendiri dan jangan simpan di git.

### Pembatasan baterai pabrikan
Xiaomi/Redmi/POCO (Autostart + Battery saver: No restrictions), Oppo/realme/vivo (izinkan aktivitas latar belakang),
Samsung (jangan masukkan ke Sleeping apps). Alarm tidak berbunyi bila aplikasi di-Force Stop atau ponsel mati.

## Build sendiri
Flutter **3.29.3**, JDK 17, Android SDK.

    ./tool/setup_android.sh      # membuat folder android/ + kode native + audio azan (perlu internet)
    flutter pub get && flutter gen-l10n
    flutter analyze && flutter test
    flutter build apk --release

## Struktur
- `lib/` app, core, design_system, localization, data, domain, features
- `android_overlay/` Kotlin: PrayerEngine (satu-satunya sumber waktu shalat), Scheduler, AlarmReceiver, AdhanService, widget
- `assets/brand/` logo SVG + PNG (dibuat ulang: `python3 tool/build_brand.py`)
- `tool/` pembuat data Qur'an, string, logo, dan skrip uji

Lihat `docs/DATA_SOURCES.md` dan `docs/LIMITATIONS.md`.

# BeatStudio

Android-first mobile digital audio workstation built with Flutter/Dart and a native C++ audio engine using Google's Oboe library.

## M001 foundation

- Flutter mobile studio starter interface.
- Dart FFI bridge for the native audio engine.
- C++ Oboe output stream generating a 440 Hz test tone.
- Low-latency and exclusive stream mode requests, where supported.
- GitHub Actions for Dart formatting, analysis, widget tests, and Android debug APK artifacts.

This test tone validates the native audio path only. Sequencing, instruments, project editing, mixing, and export are later milestones.

## Build

Install Flutter stable, Android SDK/NDK, Java 17, and Python 3.

```bash
flutter pub get
python3 tool/prepare_android.py
flutter build apk --debug
```

APK output: `build/app/outputs/flutter-apk/app-debug.apk`.

## GitHub Actions

Android CI runs on pushes to main and feature branches, pull requests, and manual dispatch. A successful build uploads `beatstudio-android-debug` for 14 days.

## Architecture

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Audio notes

Oboe requests low-latency performance and exclusive sharing, but Android may select a different mode. Measure latency and glitch performance on physical devices. Bluetooth is not assumed to be low latency.

Project licensing and bundled sample licensing will be finalized before public beta. No third-party sample packs are included in this foundation.

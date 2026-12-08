# BeatStudio

Android-first, touch-focused music production app built with Flutter/Dart and a native C++ audio engine using Google's Oboe.

## Current implementation

- Dark, responsive Flutter studio shell.
- Dart FFI bridge to the native Oboe audio engine.
- Native 440 Hz test tone for validating Android output.
- Versioned JSON project model with tempo, tracks, drum steps, and piano-roll notes.
- Interactive 16-step drum sequencer with 1/2/4-bar views and per-track level controls.
- Touch piano roll with octave navigation and note placement/removal.
- Copy project JSON to the clipboard for backup/inspection.
- GitHub Actions formatting, analysis, tests, and debug APK build workflow.

**Important:** The current sequencer and piano-roll edits are project-data editing features. They are not yet connected to sample/synth voices in the native audio engine. The only confirmed native sound path in this foundation is the test tone. Do not treat this build as a finished DAW.

## Build locally

Install Flutter stable, Android SDK/NDK, Java 17, and Python 3.

```bash
flutter pub get
python3 tool/prepare_android.py
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```

APK output: `build/app/outputs/flutter-apk/app-debug.apk`.

## CI and APK artifact

GitHub Actions runs on pushes to `main` and `feature/**`, pull requests, and manual dispatch. After Flutter checks pass, it builds a debug APK and uploads `beatstudio-android-debug` for 14 days. A debug artifact is not a signed production release.

## Architecture and roadmap

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap and milestone status](docs/ROADMAP.md)
- [Testing strategy](docs/TESTING.md)

## Audio and licensing notes

Oboe requests low-latency performance and exclusive sharing, but Android may select another mode. Measure latency and glitch performance on physical devices. Bluetooth is not assumed to be low latency.

No third-party sample packs are bundled. Sample and preset licensing/attribution requirements must be completed before public beta.

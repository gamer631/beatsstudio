# BeatStudio

Android-first mobile music studio built with Flutter/Dart and a native C++17 audio engine using Google's Oboe.

## Current implementation

- Flutter dark studio shell and navigation.
- Native low-latency Oboe output stream using a real-time callback.
- Polyphonic 16-voice sine oscillator with MIDI-note frequency mapping.
- Dart FFI controls for audio lifecycle, note-on/off, test tone and master gain.
- Versioned JSON project model for tempo, tracks, step patterns and piano-roll note events.
- Interactive 1/2/4-bar step sequencer with timed playback through native synth voices.
- Touch piano roll with note placement, removal and note audition.
- Touch-playable 12-key synth keyboard with octave navigation.
- Master output gain control and per-track levels.
- Project JSON view/copy for manual backup.
- GitHub Actions Flutter analysis/tests and Android debug APK workflow.

## Important limitations

This is an actively developed DAW foundation, **not a finished production DAW**. The sequencer currently triggers simple oscillator pitches for its tracks; it does not yet play drum samples or instrument sample libraries. The piano roll stores notes and auditions tapped notes, but it does not yet arrange/sequence piano-roll note events during transport. Mixer currently exposes master gain and sequencer track levels only. There is no filesystem project save/load, undo/redo, audio recording, WAV export, effects chain, MIDI import/export, or signed release yet.

## Build locally

Install Flutter stable, Android SDK/NDK, CMake 3.22.1, Java 17, and Python 3.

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

## Project documentation

- [Approved architecture](docs/ARCHITECTURE.md)
- [Milestone roadmap](docs/ROADMAP.md)
- [Testing strategy](docs/TESTING.md)

## Audio engineering notes

The Oboe callback uses fixed-size voice state and atomic parameter updates; it does not allocate memory or take locks in the callback. The implementation is a simple sine-wave synth, not a sampled instrument engine. Low-latency/exclusive modes are requests, not guarantees; test actual latency and underruns on physical Android devices. Bluetooth audio is not assumed to be low latency.

No third-party sample packs are bundled. Sample and preset licensing/attribution requirements must be completed before public beta.

# BeatStudio

Android-first music production studio built with Flutter/Dart and a native C++17 Oboe audio engine.

## Implemented source features

- Flutter dark studio shell with sequencer, piano roll, synth keyboard and mixer screens.
- Native Oboe low-latency output callback and Dart FFI bridge.
- 16 polyphonic sine oscillator voices with MIDI note mapping and smoothed envelopes.
- Four synthesized percussion voices: kick, snare, closed hat and open hat.
- Timed pattern playback with BPM-based step clock and piano-roll note events.
- Master gain, tone-shaping low-pass blend and feedback delay controls.
- Versioned JSON project model with tempo, drum patterns, track volume/pan fields and MIDI note events.
- Local project save/open in application documents and debounced lifecycle autosave.
- Offline stereo 44.1 kHz 16-bit PCM WAV rendering for a four-bar arrangement, with file sharing.
- GitHub Actions Flutter analysis/tests and Android debug APK workflow.

## Important limitations

This is an early-stage DAW foundation and should not be described as production-ready. Percussion is synthesized, not a sample library. The native synth is a basic sine oscillator, not a full subtractive/wavetable/sampler instrument. The mixer currently has master processing and track level controls; it does not have per-channel insert chains, EQ bands, compressor, sends, automation or meters. WAV export is an offline renderer, not live multitrack recording. There is no MIDI device support, audio input recording, plugin hosting, undo/redo, cloud sync, or signed production release yet.

## Build locally

Install Flutter stable, Android SDK/NDK, CMake 3.22.1, Java 17 and Python 3.

```bash
flutter pub get
python3 tool/prepare_android.py
dart format lib test
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```

APK output: `build/app/outputs/flutter-apk/app-debug.apk`.

## CI

GitHub Actions runs Flutter formatting, analysis and tests, then builds a debug APK and uploads the `beatstudio-android-debug` artifact for 14 days. A debug artifact is not a signed release.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Testing strategy](docs/TESTING.md)

## Audio engineering

The audio callback uses fixed-size voice and delay state, atomics for UI-to-audio parameter updates, and no locks or dynamic allocations in the callback. Low-latency/exclusive modes are requests, not guarantees. Measure latency, underruns, power use and thermal behavior on real Android devices. Bluetooth audio is not assumed to be low latency.

No third-party samples or presets are bundled. Any future sample library needs documented licensing and attribution.

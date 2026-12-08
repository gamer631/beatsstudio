# BeatStudio — Android-First Architecture

**Status:** Architecture proposal — awaiting approval before implementation  
**Repository:** https://github.com/gamer631/beatsstudio  
**Product:** BeatStudio, a mobile-first digital audio workstation (DAW)

## 1. Product goal

Build a production-minded music production app for Android first, with a touch-first interface and a native real-time audio engine. This GitHub repository is the source of truth. Every milestone must be committed, tested, and documented here. Android APKs are produced by GitHub Actions and attached to GitHub Releases only after required checks pass.

The initial target is Android phones and tablets. The architecture leaves a path to iOS and desktop later, but those platforms must not delay the first usable Android release.

## 2. Technology decisions

| Area | Choice | Responsibility |
|---|---|---|
| App UI | Flutter + Dart | Screens, touch interaction, navigation, accessibility |
| State | Riverpod | UI/application state; never real-time audio state |
| Native boundary | Dart FFI with a versioned C ABI | Commands, parameter updates, engine lifecycle |
| Audio engine | C++17 or newer | DSP, voices, mixing, scheduling, rendering |
| Android audio I/O | Oboe | Low-latency device streams |
| Persistence | Versioned JSON manifest + binary assets | Projects, presets, samples, migrations |
| Tests | Dart tests + native C++ tests + device smoke tests | Correctness and regression prevention |
| CI/CD | GitHub Actions | Formatting, analysis, tests, Android APK build, release artifacts |

Flutter is not used to process audio samples. Dart garbage collection, UI frame scheduling, and platform-channel callbacks must never run on the audio callback thread.

## 3. High-level architecture

~~~text
Flutter presentation (Android)
  ├── Home / project browser
  ├── Transport and timeline
  ├── Channel Rack / step sequencer
  ├── Piano Roll
  ├── Playlist / arrangement
  ├── Instrument and sampler panels
  └── Mixer / effects / meters
          |
          v
Dart application layer (Riverpod)
  ├── Project and undo/redo services
  ├── Commands, parameter models, automation
  ├── Asset and preset management
  └── FFI bridge (versioned C ABI)
          |
          v
Native C++ audio engine
  ├── Audio device adapter (Oboe)
  ├── Real-time callback and clock
  ├── Sample-accurate event scheduler
  ├── Track/voice graph and mixer
  ├── Instruments, sampler and DSP effects
  ├── Offline renderer
  └── Lock-free telemetry and command queues
          |
          v
Android audio device / output
~~~

## 4. Real-time audio safety rules

- The audio callback performs bounded work only.
- No heap allocation, mutex locking, file/network I/O, logging, Dart callbacks, or blocking calls on the real-time thread.
- UI-to-engine changes travel through bounded, thread-safe command queues; parameter events may carry target sample-frame positions.
- Metering and diagnostics use preallocated telemetry buffers and are read outside the callback.
- All queues have explicit capacity and overflow behavior. Overflow must be observable and must not corrupt engine state.
- Engine shutdown, device loss, and stream reconfiguration use explicit lifecycle states.
- The engine fails safely when memory, CPU, sample, or voice limits are reached.

The initial engine uses float32 internal processing. Sample rates and buffer sizes are selected from device capabilities rather than assuming a single latency value. Latency goals are measured on physical devices and reported as test results; they are not promised in advance.

## 5. Android audio strategy

- Use Oboe for native low-latency output, requesting low-latency performance mode and exclusive sharing where supported.
- Prefer the device's native sample rate and low-latency callback configuration when available.
- Handle route changes (speaker, wired headset, USB audio, Bluetooth) and device disconnection without crashing.
- Bluetooth latency is device-dependent and must not be represented as low-latency performance.
- Include a safe fallback configuration for devices that cannot provide the preferred stream.
- Keep audio-device code behind an interface so future Apple and desktop backends do not leak into DSP code.

## 6. First-release music workflow

### Transport and project
- Create, open, save, duplicate, and rename projects.
- Tempo, time signature, play, pause, stop, loop range, count-in, and metronome.
- Autosave/recovery with clear project-version handling.

### Step sequencer
- 16-step default pattern, expandable to 32 and 64 steps.
- Multiple instrument channels and pattern variations.
- Per-step velocity and probability in the first sequencer iterations.
- Swing and humanization added only with deterministic, testable scheduling.

### Instruments
- Drum sampler with kick, snare, clap, closed/open hi-hat, percussion and user-loaded samples.
- Sample playback with start/end points, pitch, gain, envelope, and loop controls.
- Basic subtractive synthesizer with oscillator, filter, ADSR envelope, and LFO.
- Presets and sample packs require clear licensing and attribution metadata.

### Arrangement and editing
- Piano Roll with note drawing, resizing, moving, velocity editing, snapping, and zoom.
- Playlist/arrangement with patterns and audio clips.
- Undo/redo for user-visible edits.

### Mixer and effects
- Track gain, pan, mute, solo, and master output.
- Initial effects: EQ, compressor, reverb, and delay.
- Clipping indicators and basic peak metering.
- Effect automation only after the automation event path is tested.

### Export
- First export target: WAV (16-bit and 24-bit PCM; optional 32-bit float).
- Offline rendering must be deterministic for the same project, engine version, and render settings.
- Export runs outside the real-time callback and provides progress/cancel handling.

## 7. Project format

Use a versioned project directory, packaged as a .bsp archive when sharing:

~~~text
MySong.bsp/
  project.json
  assets/
    samples/
    recordings/
  presets/
  thumbnails/
  metadata/
~~~

The manifest stores project version, tempo, time signature, tracks, patterns, clips, instruments, effect chains, automation, and asset references. Binary sample data remains separate from JSON. Every project version has a migration path and validation before loading. Missing or invalid assets produce actionable warnings rather than silent data loss.

## 8. Android app structure

~~~text
apps/
  mobile/
    lib/
      app/
      core/
      features/
        projects/
        transport/
        sequencer/
        piano_roll/
        arrangement/
        instruments/
        mixer/
        export/
      audio/
        engine_bridge.dart
      main.dart
    android/
      app/
      CMakeLists.txt
    test/
native/
  audio_engine/
    include/
    src/
    tests/
    CMakeLists.txt
packages/
  project_format/
  design_system/
assets/
  presets/
  sample_packs/
docs/
  ARCHITECTURE.md
  ROADMAP.md
  TESTING.md
.github/
  workflows/
    android-ci.yml
    android-release.yml
~~~

The exact package boundaries may be refined during implementation, but the separation between Flutter UI, project/application services, FFI, and native engine must remain.

## 9. Mobile UI/UX principles

- Touch-first controls with large hit targets and no desktop-only interaction assumptions.
- Portrait and landscape layouts; compact layouts for smaller phones and expanded panels for tablets.
- Dark studio theme with readable contrast, clear selection states, and scalable text.
- Horizontal/vertical zoom and scroll that remain usable on touch screens.
- No important action depends only on hover, right-click, or keyboard shortcuts.
- Accessible labels, semantic controls, and a reduced-motion option.
- Keep waveform, piano-roll, and meter rendering efficient; virtualize long timelines and avoid rebuilding the entire project on every parameter change.

## 10. Quality gates

A milestone is complete only when its acceptance checks pass.

- Dart: formatter, analyzer, unit/widget tests.
- C++: compiler warnings, unit tests, sanitizer-capable host tests where practical.
- Audio: deterministic scheduler/DSP tests, callback allocation checks, clipping and lifecycle tests.
- Android: debug and release builds; install/launch smoke test on an emulator and at least one physical Android device before claiming device compatibility.
- Performance: measure callback duration, underruns/xruns, memory use, and UI frame stability on documented test devices.
- Project safety: malformed project and missing-asset tests; migration tests across supported versions.
- Security: validate imported file sizes/types and archive paths; never extract untrusted archives outside the project sandbox.

## 11. GitHub APK delivery

1. **CI artifact:** build a debug APK for pull requests and main-branch commits after formatting, analysis, tests, and native build checks pass.
2. **Release APK:** build a signed release APK only when release signing secrets are configured. Signing credentials must be stored as GitHub Actions secrets, never committed to the repository.

If signing secrets are not configured, CI may publish an unsigned/debug APK artifact clearly labelled as such. The workflow must not claim that an unsigned APK is a signed production release. Release notes include version, commit, test status, supported Android range, and known limitations.

## 12. Milestone plan

### M001 — Repository foundation and Android audio proof
- Flutter Android project skeleton and native CMake integration.
- Versioned C ABI and engine lifecycle.
- Oboe output stream with safe start/stop/device-loss handling.
- Generated test tone and basic audio diagnostics.
- GitHub Actions for formatting, analysis, native tests, and APK artifact.
- **Acceptance:** CI passes; APK builds; app launches; test tone plays on emulator/physical device where audio output is available; no Dart work occurs in the audio callback.

### M002 — Project model and transport
- Versioned project manifest, create/save/load, tempo and transport.
- Deterministic sample-frame clock and scheduler tests.
- **Acceptance:** project round-trip tests pass; play/stop/loop behavior is sample-frame deterministic.

### M003 — Step sequencer and drum sampler
- Multi-channel step sequencer, sample import, drum voices, velocity.
- **Acceptance:** patterns survive save/load; no callback allocations; audio regression tests pass.

### M004 — Piano Roll and arrangement
- Note editing, snapping, patterns, clips, basic undo/redo.
- **Acceptance:** editing and undo/redo tests pass; UI remains responsive with the defined stress project.

### M005 — Instruments and mixer
- Subtractive synth, mixer routing, EQ, compressor, reverb and delay.
- **Acceptance:** DSP regression tests pass; clipping and CPU telemetry are visible.

### M006 — WAV export and project recovery
- Deterministic offline rendering, WAV export, autosave and recovery.
- **Acceptance:** exported WAV metadata and sample data validate; interrupted-save recovery tests pass.

### M007 — Beta hardening and Android release
- Device compatibility matrix, accessibility, performance profiling, crash fixes, documentation and signed release workflow.
- **Acceptance:** all release gates pass on documented test devices; GitHub Release contains the tested APK and changelog.

## 13. Explicit first-release boundaries

The first Android release will not promise VST3 support, desktop plugin hosting, cloud collaboration, AI music generation, or professional-grade time-stretching. These require separate design and validation. iOS and desktop are future targets, not part of the first Android APK acceptance gate.

## 14. Approval gate

This document records the proposed architecture and milestones. **No application source code should be implemented until the user approves this architecture.** After approval, begin M001, keep each milestone in a focused pull request, and report actual build/test evidence rather than assumed completion.

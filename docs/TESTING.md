# Testing strategy

## Flutter
- `dart format lib test`
- `flutter analyze --no-fatal-infos` (the current stable SDK emits a deprecation info for the Material import; errors and warnings remain fatal)
- `flutter test`
- Project JSON round-trip and schema rejection tests.
- Widget tests for navigation and editing workflows as screens are integrated.

## Native Android
- Configure generated Android host using `python3 tool/prepare_android.py`.
- Build debug APK with Flutter/Gradle.
- Add host-side C++ tests for event scheduling, DSP, and project-independent audio logic as those modules are introduced.
- Test Oboe lifecycle and audio route changes on physical devices.

## Release acceptance
- Verify debug/release APK artifacts from GitHub Actions.
- Install and launch on documented Android devices.
- Verify actual audio output, underrun behavior, memory use, and UI responsiveness.
- Never infer physical-device compatibility from a successful CI build alone.

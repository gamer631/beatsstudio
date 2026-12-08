# BeatStudio roadmap

Status is based on code present in the repository, not planned work.

| Milestone | Scope | Status |
|---|---|---|
| M001 | Flutter shell, C ABI, Oboe test tone, Android CI | Implemented in source; CI/APK verification pending |
| M002 | Versioned project model, tempo, project data serialization | Partial: JSON model and clipboard export; filesystem save/load and transport clock remain |
| M003 | Step sequencer, drum sampler, velocity | Partial: editable step patterns and track levels; native sample voices and velocity remain |
| M004 | Piano roll, arrangement, undo/redo | Partial: touch note grid; note resizing, arrangement clips, undo/redo remain |
| M005 | Synth, mixer routing, EQ, compressor, reverb, delay | Not implemented |
| M006 | Deterministic WAV export, autosave, recovery | Not implemented |
| M007 | Device matrix, accessibility, profiling, signed release | Not implemented |

## Delivery rules

- Keep UI/application models separate from the native real-time audio callback.
- Never claim a feature is audio-connected until it produces/records sound through the engine and has an integration test.
- Do not call an APK production-ready until a release build, signing, installation, launch, and physical-device audio checks pass.
- Attach CI artifacts only after the corresponding workflow run has uploaded them successfully.

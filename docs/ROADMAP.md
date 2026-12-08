# BeatStudio roadmap

Status reflects source code committed to the default branch; a feature is not considered production-complete merely because a UI exists.

| Milestone | Scope | Status |
|---|---|---|
| M001 | Flutter shell, C ABI, Oboe output, Android CI | Implemented in source; CI/APK verification pending |
| M002 | Versioned project model, tempo, persistence, transport | Partial: JSON model and timed step transport; filesystem save/load and robust clock sync remain |
| M003 | Step sequencer, drum sampler, velocity | Partial: editable patterns and playback via oscillator voices; sample playback, per-step velocity and swing remain |
| M004 | Piano roll, arrangement, undo/redo | Partial: touch note grid and audition; note lengths/velocity editing, piano-roll transport, clips and undo/redo remain |
| M005 | Synth, mixer routing, EQ, compressor, reverb, delay | Partial: 16-voice sine synth and master gain; synthesis controls, routing, effects and metering remain |
| M006 | Recording, deterministic WAV export, autosave, recovery | Not implemented |
| M007 | Device matrix, accessibility, profiling, signed release | Not implemented |

## Delivery gates

- Keep UI/application models separate from the native real-time audio callback.
- Add integration tests for every feature claimed to produce or record sound.
- Verify project save/load across app restarts before calling persistence complete.
- Do not call an APK production-ready until a release build, signing, installation, launch and physical-device audio checks pass.
- Attach CI artifacts only after the corresponding workflow run uploads them successfully.

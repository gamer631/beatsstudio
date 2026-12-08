# BeatStudio roadmap

Status reflects committed source, not a production acceptance claim.

| Milestone | Scope | Status |
|---|---|---|
| M001 | Flutter shell, C ABI, Oboe output, Android CI | Implemented in source; latest CI/APK verification pending |
| M002 | Versioned project model, local save/open, autosave, transport | Partial: JSON persistence and debounced autosave; crash-safe transactional saves and full lifecycle recovery remain |
| M003 | Sequencer, percussion, velocity, swing | Partial: four synthesized drum voices and timed patterns; sample import, velocity lanes, swing and pattern chaining remain |
| M004 | Piano roll, arrangement, undo/redo | Partial: note events are sequenced and rendered to WAV; clip arrangement, note editing, quantize and undo/redo remain |
| M005 | Instruments, mixer routing, effects | Partial: 16-voice sine synth, master gain, filter blend and delay; full synth engine, per-channel mixer, EQ, compressor, reverb and metering remain |
| M006 | Recording, deterministic WAV export | Partial: offline stereo PCM WAV renderer; live input recording and realtime capture remain |
| M007 | Device matrix, accessibility, profiling, signed release | Not complete; CI and physical Android validation required |

## Release gates

- Flutter analysis and tests must pass on the final commit.
- Android debug APK must build and be uploaded by CI.
- Test installation, launch, audio routes, transport, project save/load and export on physical devices.
- Profile underruns, latency, memory, battery and thermal behavior.
- A signed production APK requires release signing credentials supplied securely through GitHub Actions secrets.

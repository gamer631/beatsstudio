import 'dart:ffi' as ffi;

class AudioEngine {
  ffi.DynamicLibrary? _library;
  late final int Function() _start;
  late final int Function() _stop;
  late final int Function() _isRunning;
  late final int Function(int) _setTestTone;
  late final int Function(int, int, double) _noteOn;
  late final int Function(int) _noteOff;
  late final int Function(double) _setMasterGain;
  late final int Function(int, double) _drumTrigger;
  late final int Function(double, double) _setEffects;
  String? error;

  AudioEngine() {
    try {
      _library = ffi.DynamicLibrary.open('libbeatstudio_audio.so');
      _start = _library!.lookupFunction<ffi.Int32 Function(), int Function()>('bs_audio_start');
      _stop = _library!.lookupFunction<ffi.Int32 Function(), int Function()>('bs_audio_stop');
      _isRunning = _library!.lookupFunction<ffi.Int32 Function(), int Function()>('bs_audio_is_running');
      _setTestTone = _library!.lookupFunction<ffi.Int32 Function(ffi.Int32), int Function(int)>('bs_audio_set_test_tone');
      _noteOn = _library!.lookupFunction<ffi.Int32 Function(ffi.Int32, ffi.Int32, ffi.Float), int Function(int, int, double)>('bs_audio_note_on');
      _noteOff = _library!.lookupFunction<ffi.Int32 Function(ffi.Int32), int Function(int)>('bs_audio_note_off');
      _setMasterGain = _library!.lookupFunction<ffi.Int32 Function(ffi.Float), int Function(double)>('bs_audio_set_master_gain');
      _drumTrigger = _library!.lookupFunction<ffi.Int32 Function(ffi.Int32, ffi.Float), int Function(int, double)>('bs_audio_drum_trigger');
      _setEffects = _library!.lookupFunction<ffi.Int32 Function(ffi.Float, ffi.Float), int Function(double, double)>('bs_audio_set_effects');
    } catch (e) {
      error = 'Native audio is not available in this build: $e';
    }
  }

  bool get available => _library != null;
  bool get isRunning => available && _isRunning() == 1;
  bool start() => available && _start() == 0;
  bool stop() => available && _stop() == 0;
  bool setTestTone(bool enabled) => available && _setTestTone(enabled ? 1 : 0) == 0;
  bool noteOn(int voice, int midiNote, {double velocity = 0.8}) =>
      available && _noteOn(voice, midiNote, velocity) == 0;
  bool noteOff(int voice) => available && _noteOff(voice) == 0;
  bool setMasterGain(double gain) => available && _setMasterGain(gain) == 0;
  bool triggerDrum(int type, {double velocity = 0.8}) =>
      available && _drumTrigger(type, velocity) == 0;
  bool setEffects({double filter = 0, double delay = 0}) =>
      available && _setEffects(filter, delay) == 0;
}

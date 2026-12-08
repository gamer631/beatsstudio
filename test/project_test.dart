import 'package:flutter_test/flutter_test.dart';
import 'package:beatstudio/domain/project.dart';
import 'package:beatstudio/services/wav_exporter.dart';

void main() {
  test('project survives a JSON round trip', () {
    final original = BeatProject(name: 'Night Drive', tempo: 128);
    original.tracks.first.steps[1] = true;
    final restored = BeatProject.decode(original.encode());
    expect(restored.name, 'Night Drive');
    expect(restored.tempo, 128);
    expect(restored.tracks.first.steps[1], isTrue);
    expect(restored.tracks.length, original.tracks.length);
    original.notes.add(BeatNote(pitch: 60, step: 3, length: 2, velocity: 0.7));
    original.clips.add(BeatClip(trackIndex: 1, startStep: 16, lengthSteps: 8));
    final withNote = BeatProject.decode(original.encode());
    expect(withNote.notes.single.pitch, 60);
    expect(withNote.notes.single.length, 2);
    expect(withNote.clips.single.startStep, 16);
    expect(withNote.clips.single.lengthSteps, 8);
  });

  test('WAV renderer writes a valid stereo PCM RIFF header', () {
    final project = BeatProject(tempo: 120);
    project.notes.add(BeatNote(pitch: 69, step: 0, length: 4));
    final bytes = WavExporter().renderBytes(project, bars: 1);
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
    expect(String.fromCharCodes(bytes.sublist(36, 40)), 'data');
    expect(bytes.length, greaterThan(44));
  });

  test('project rejects an unsupported schema version', () {
    expect(() => BeatProject.decode('{"schemaVersion":99}'), throwsFormatException);
  });
}

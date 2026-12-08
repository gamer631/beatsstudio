import 'package:flutter_test/flutter_test.dart';
import 'package:beatstudio/domain/project.dart';

void main() {
  test('project survives a JSON round trip', () {
    final original = BeatProject(name: 'Night Drive', tempo: 128);
    original.tracks.first.steps[1] = true;
    final restored = BeatProject.decode(original.encode());
    expect(restored.name, 'Night Drive');
    expect(restored.tempo, 128);
    expect(restored.tracks.first.steps[1], isTrue);
    expect(restored.tracks.length, original.tracks.length);
  });

  test('project rejects an unsupported schema version', () {
    expect(() => BeatProject.decode('{"schemaVersion":99}'), throwsFormatException);
  });
}

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../domain/project.dart';

class WavExporter {
  static const int sampleRate = 44100;

  Uint8List renderBytes(BeatProject project, {int bars = 4}) {
    final samplesPerStep = (sampleRate * 60 / project.tempo / project.stepsPerBeat).round();
    final totalSteps = project.stepsPerBar * bars;
    final frameCount = totalSteps * samplesPerStep;
    final pcm = Int16List(frameCount * 2);
    final voices = <_RenderVoice>[];
    for (final note in project.notes) {
      voices.add(_RenderVoice(
        start: note.step * samplesPerStep,
        end: (note.step + note.length) * samplesPerStep,
        frequency: 440 * math.pow(2, (note.pitch - 69) / 12),
        gain: note.velocity.clamp(0.0, 1.0).toDouble() * 0.22,
      ));
    }

    for (var frame = 0; frame < frameCount; frame++) {
      final step = frame ~/ samplesPerStep;
      final localFrame = frame % samplesPerStep;
      var mix = 0.0;
      for (final voice in voices) {
        if (frame < voice.start || frame >= voice.end) continue;
        final elapsed = frame - voice.start;
        final release = voice.end - frame;
        final envelope = (math.min(1.0, elapsed / (sampleRate * 0.008)) *
            math.min(1.0, release / (sampleRate * 0.04))).toDouble();
        mix += math.sin(2 * math.pi * voice.frequency * elapsed / sampleRate) * voice.gain * envelope;
      }

      final patternStep = step % project.stepsPerBar;
      for (var trackIndex = 0; trackIndex < project.tracks.length; trackIndex++) {
        final track = project.tracks[trackIndex];
        final arranged = project.clips.isEmpty || project.clips.any((clip) => clip.trackIndex == trackIndex && step >= clip.startStep && step < clip.startStep + clip.lengthSteps);
        if (!arranged || track.steps.isEmpty || !track.steps[patternStep % track.steps.length]) continue;
        final time = localFrame / sampleRate;
        final gain = track.volume.clamp(0.0, 1.0).toDouble();
        if (trackIndex == 0 || track.name.toLowerCase().contains('kick')) {
          final frequency = 48 + 90 * math.exp(-time * 24);
          mix += math.sin(2 * math.pi * frequency * time) * math.exp(-time * 16) * gain * 0.7;
        } else if (trackIndex == 1 || track.name.toLowerCase().contains('snare')) {
          final noise = math.sin((frame * 127.1 + 311.7) * 12.9898) * 0.5;
          mix += noise * math.exp(-time * 28) * gain * 0.18;
        } else {
          final noise = math.sin((frame * 78.233 + 17.17) * 9.123);
          mix += noise * math.exp(-time * 65) * gain * 0.10;
        }
      }
      final sample = (mix.clamp(-0.98, 0.98) * 32767).round();
      pcm[frame * 2] = sample;
      pcm[frame * 2 + 1] = sample;
    }

    return _wavBytes(pcm);
  }

  Future<File> export(BeatProject project, {int bars = 4}) async {
    final bytes = renderBytes(project, bars: bars);
    final root = await getApplicationDocumentsDirectory();
    final output = File('${root.path}/BeatStudio/Exports');
    if (!await output.exists()) await output.create(recursive: true);
    final name = project.name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    final file = File('${output.path}/${name.isEmpty ? 'BeatStudio' : name}.wav');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Uint8List _wavBytes(Int16List pcm) {
    const channels = 2;
    const bitsPerSample = 16;
    final dataSize = pcm.length * 2;
    final bytes = ByteData(44 + dataSize);
    void text(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes.setUint8(offset + i, value.codeUnitAt(i));
      }
    }
    text(0, 'RIFF');
    bytes.setUint32(4, 36 + dataSize, Endian.little);
    text(8, 'WAVE');
    text(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, channels, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * channels * bitsPerSample ~/ 8, Endian.little);
    bytes.setUint16(32, channels * bitsPerSample ~/ 8, Endian.little);
    bytes.setUint16(34, bitsPerSample, Endian.little);
    text(36, 'data');
    bytes.setUint32(40, dataSize, Endian.little);
    for (var i = 0; i < pcm.length; i++) {
      bytes.setInt16(44 + i * 2, pcm[i], Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}

class _RenderVoice {
  _RenderVoice({required this.start, required this.end, required this.frequency, required this.gain});
  final int start;
  final int end;
  final num frequency;
  final double gain;
}

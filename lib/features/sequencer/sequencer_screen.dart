import 'dart:async';
import 'package:flutter/material.dart';
import '../../audio/audio_engine.dart';
import '../../domain/project.dart';

class SequencerScreen extends StatefulWidget {
  const SequencerScreen({super.key, required this.project, required this.onChanged, required this.audio});
  final BeatProject project;
  final VoidCallback onChanged;
  final AudioEngine audio;

  @override
  State<SequencerScreen> createState() => _SequencerScreenState();
}

class _SequencerScreenState extends State<SequencerScreen> {
  int _bars = 1;
  Timer? _clock;
  int _playhead = 0;

  void _togglePlayback() {
    if (_clock != null) {
      _clock?.cancel();
      _clock = null;
      setState(() {});
      return;
    }
    if (!widget.audio.available) return;
    final stepMicros = (60000000 / widget.project.tempo / widget.project.stepsPerBeat).round();
    _clock = Timer.periodic(Duration(microseconds: stepMicros), (_) {
      final globalStep = _playhead;
      final step = globalStep % widget.project.stepsPerBar;
      for (var i = 0; i < widget.project.tracks.length && i < 4; i++) {
        final track = widget.project.tracks[i];
        final arranged = widget.project.clips.isEmpty || widget.project.clips.any((clip) => clip.trackIndex == i && globalStep >= clip.startStep && globalStep < clip.startStep + clip.lengthSteps);
        if (arranged && track.steps[step % track.steps.length]) {
          if (i < 4) widget.audio.triggerDrum(i, velocity: track.volume);
        }
      }
      for (var n = 0; n < widget.project.notes.length; n++) {
        final note = widget.project.notes[n];
        if (note.step == globalStep) {
          final voice = 4 + (n % 12);
          widget.audio.noteOn(voice, note.pitch, velocity: note.velocity);
          Future<void>.delayed(Duration(microseconds: stepMicros * note.length), () => widget.audio.noteOff(voice));
        }
      }
      setState(() => _playhead = (_playhead + 1) % (widget.project.stepsPerBar * _bars));
    });
    setState(() {});
  }

  @override
  void dispose() {
    _clock?.cancel();
    for (var i = 0; i < 4; i++) { widget.audio.noteOff(i); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    final totalSteps = project.stepsPerBar * _bars;
    return Scaffold(
      appBar: AppBar(title: const Text('STEP SEQUENCER'), actions: [
        IconButton(onPressed: _togglePlayback, icon: Icon(_clock == null ? Icons.play_arrow : Icons.stop), tooltip: _clock == null ? 'Play pattern' : 'Stop pattern'),
        PopupMenuButton<int>(
          initialValue: _bars,
          onSelected: (value) => setState(() => _bars = value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 1, child: Text('1 bar')),
            PopupMenuItem(value: 2, child: Text('2 bars')),
            PopupMenuItem(value: 4, child: Text('4 bars')),
          ],
          icon: const Icon(Icons.view_week_outlined),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(children: [
            Expanded(child: Text(project.name, style: Theme.of(context).textTheme.titleLarge)),
            Text('${project.tempo.round()} BPM', style: const TextStyle(color: Color(0xFFBDAAFF))),
          ]),
          const SizedBox(height: 8),
          const Text('Tap cells to program a pattern. Purple cells mark active steps.', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 20),
          for (final track in project.tracks) ...[
            Row(children: [
              SizedBox(width: 82, child: Text(track.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
              Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: totalSteps * 24.0, child: Row(children: List.generate(totalSteps, (index) {
                final stepIndex = index % track.steps.length;
                final active = track.steps[stepIndex];
                final playing = _playhead == index;
                final beatStart = index % project.stepsPerBar == 0;
                return Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: GestureDetector(
                    onTap: () {
                      setState(() => track.steps[stepIndex] = !track.steps[stepIndex]);
                      widget.onChanged();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      height: 38,
                      decoration: BoxDecoration(
                        color: playing ? Colors.white : (active ? Color(track.color) : (beatStart ? Colors.white12 : const Color(0xFF242431))),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: active ? Colors.white24 : Colors.white.withValues(alpha: 0.04)),
                      ),
                      child: active ? const Icon(Icons.circle, size: 8, color: Color(0xFF171722)) : null,
                    ),
                  ),
                ));
              }))))),
            ]),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 18),
          const Text('TRACK CONTROLS', style: TextStyle(letterSpacing: 1, fontWeight: FontWeight.bold)),
          for (final track in project.tracks)
            Row(children: [
              SizedBox(width: 82, child: Text(track.name, style: const TextStyle(fontSize: 11, color: Colors.white70))),
              const Icon(Icons.volume_down, size: 16),
              Expanded(child: Slider(value: track.volume.clamp(0.0, 1.0).toDouble(), onChanged: (v) {
                setState(() => track.volume = v);
                widget.onChanged();
              })),
              SizedBox(width: 32, child: Text('${(track.volume * 100).round()}%', style: const TextStyle(fontSize: 10))),
            ]),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              for (final track in project.tracks) {
                for (var i = 0; i < track.steps.length; i++) {
                  track.steps[i] = false;
                }
              }
              setState(() {});
              widget.onChanged();
            },
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('CLEAR PATTERN'),
          ),
        ],
      ),
    );
  }
}

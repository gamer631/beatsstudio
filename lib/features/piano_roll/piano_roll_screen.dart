import 'package:flutter/material.dart';
import '../../audio/audio_engine.dart';
import '../../domain/project.dart';

class PianoRollScreen extends StatefulWidget {
  const PianoRollScreen({super.key, required this.project, required this.onChanged, required this.audio});
  final BeatProject project;
  final VoidCallback onChanged;
  final AudioEngine audio;

  @override
  State<PianoRollScreen> createState() => _PianoRollScreenState();
}

class _PianoRollScreenState extends State<PianoRollScreen> {
  static const _pitchNames = ['C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B'];
  int _octave = 4;
  int _bars = 1;

  @override
  Widget build(BuildContext context) {
    final steps = widget.project.stepsPerBar * _bars;
    return Scaffold(
      appBar: AppBar(title: const Text('PIANO ROLL'), actions: [
        IconButton(onPressed: () => setState(() => _octave = (_octave + 1).clamp(1, 7).toInt()), icon: const Icon(Icons.keyboard_arrow_up)),
        IconButton(onPressed: () => setState(() => _octave = (_octave - 1).clamp(1, 7).toInt()), icon: const Icon(Icons.keyboard_arrow_down)),
      ]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Text('OCTAVE $_octave', style: const TextStyle(color: Color(0xFFBDAAFF), fontWeight: FontWeight.bold)),
            const Spacer(),
            DropdownButton<int>(value: _bars, items: const [
              DropdownMenuItem(value: 1, child: Text('1 BAR')),
              DropdownMenuItem(value: 2, child: Text('2 BARS')),
              DropdownMenuItem(value: 4, child: Text('4 BARS')),
            ], onChanged: (v) => setState(() => _bars = v ?? 1)),
          ]),
        ),
        Expanded(child: ListView.builder(
          itemCount: 24,
          itemBuilder: (context, row) {
            final pitch = (_octave * 12 + 11) - row;
            final noteName = '${_pitchNames[pitch % 12]}${pitch ~/ 12 - 1}';
            final isBlack = _pitchNames[pitch % 12].contains('♯');
            return SizedBox(
              height: 30,
              child: Row(children: [
                Container(
                  width: 48,
                  alignment: Alignment.center,
                  color: isBlack ? const Color(0xFF242431) : const Color(0xFF343442),
                  child: Text(noteName, style: TextStyle(fontSize: 10, color: isBlack ? Colors.white70 : Colors.white)),
                ),
                Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: steps * 24.0, child: Row(children: List.generate(steps, (column) {
                  final matches = widget.project.notes.where((n) => n.pitch == pitch && n.step == column).toList();
                  final existing = matches.isEmpty ? null : matches.first;
                  final beat = column % widget.project.stepsPerBar == 0;
                  return Expanded(child: GestureDetector(
                    onTap: () {
                      setState(() {
                        if (existing == null) {
                          widget.project.notes.add(BeatNote(pitch: pitch, step: column));
                          widget.audio.noteOn(0, pitch, velocity: 0.65);
                          Future<void>.delayed(const Duration(milliseconds: 180), () => widget.audio.noteOff(0));
                        } else {
                          widget.project.notes.remove(existing);
                        }
                      });
                      widget.onChanged();
                    },
                    child: Container(
                      margin: const EdgeInsets.all(0.5),
                      decoration: BoxDecoration(
                        color: existing != null ? const Color(0xFF9B7BFF) : (beat ? Colors.white12 : const Color(0xFF1B1B27)),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ));
                }))))),
              ]),
            );
          },
        )),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Text('${widget.project.notes.length} NOTES', style: const TextStyle(color: Colors.white60, fontSize: 11)),
            const Spacer(),
            TextButton.icon(onPressed: () {
              setState(() => widget.project.notes.clear());
              widget.onChanged();
            }, icon: const Icon(Icons.delete_outline), label: const Text('CLEAR')),
          ]),
        ),
      ]),
    );
  }
}

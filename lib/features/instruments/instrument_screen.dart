import 'package:flutter/material.dart';
import '../../audio/audio_engine.dart';

class InstrumentScreen extends StatefulWidget {
  const InstrumentScreen({super.key, required this.audio});
  final AudioEngine audio;

  @override
  State<InstrumentScreen> createState() => _InstrumentScreenState();
}

class _InstrumentScreenState extends State<InstrumentScreen> {
  int _octave = 4;
  final Set<int> _held = {};

  static const _names = ['C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B'];

  void _on(int note) {
    if (!widget.audio.available || _held.contains(note)) return;
    _held.add(note);
    widget.audio.noteOn(note % 16, note, velocity: 0.8);
    setState(() {});
  }

  void _off(int note) {
    _held.remove(note);
    widget.audio.noteOff(note % 16);
    setState(() {});
  }

  @override
  void dispose() {
    for (final note in _held) {
      widget.audio.noteOff(note % 16);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = _octave * 12 + 12;
    return Scaffold(
      appBar: AppBar(title: const Text('INSTRUMENTS')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('POLY SYNTH', style: TextStyle(letterSpacing: 1.5, color: Color(0xFFBDAAFF), fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Simple real-time oscillator instrument. Press and hold a key to play.', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 20),
          Row(children: [
            const Text('OCTAVE'),
            IconButton(onPressed: () => setState(() => _octave = (_octave - 1).clamp(1, 7).toInt()), icon: const Icon(Icons.remove_circle_outline)),
            Text('$_octave', style: const TextStyle(fontWeight: FontWeight.bold)),
            IconButton(onPressed: () => setState(() => _octave = (_octave + 1).clamp(1, 7).toInt()), icon: const Icon(Icons.add_circle_outline)),
          ]),
          const SizedBox(height: 12),
          Expanded(child: LayoutBuilder(builder: (context, constraints) {
            final keyWidth = constraints.maxWidth / 12;
            return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: List.generate(12, (i) {
              final note = base + i;
              final black = _names[i].contains('♯');
              final held = _held.contains(note);
              return Expanded(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: GestureDetector(
                  onTapDown: (_) => _on(note),
                  onTapUp: (_) => _off(note),
                  onTapCancel: () => _off(note),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 70),
                    width: keyWidth,
                    decoration: BoxDecoration(
                      color: held ? const Color(0xFFB69CFF) : (black ? const Color(0xFF292936) : const Color(0xFFE8E5F0)),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: Colors.black26),
                    ),
                    alignment: Alignment.bottomCenter,
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_names[i], style: TextStyle(fontSize: 10, color: black && !held ? Colors.white70 : const Color(0xFF171722))),
                  ),
                ),
              ));
            }));
          })),
          const SizedBox(height: 16),
          Text(widget.audio.available ? 'AUDIO ENGINE READY' : (widget.audio.error ?? 'Audio unavailable'),
            style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ]),
      ),
    );
  }
}

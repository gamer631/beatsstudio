import 'package:flutter/material.dart';

import '../../domain/project.dart';

class ArrangementScreen extends StatefulWidget {
  const ArrangementScreen({super.key, required this.project, required this.onChanged});
  final BeatProject project;
  final VoidCallback onChanged;

  @override
  State<ArrangementScreen> createState() => _ArrangementScreenState();
}

class _ArrangementScreenState extends State<ArrangementScreen> {
  static const int _bars = 4;

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    final totalSteps = project.stepsPerBar * _bars;
    return Scaffold(
      appBar: AppBar(title: const Text('ARRANGEMENT')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Text('SONG TIMELINE', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.5, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Tap an empty cell to add a four-step pattern clip. Long-press a clip to remove it.', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 18),
          Row(children: [
            const SizedBox(width: 82),
            Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: totalSteps * 24.0, child: Row(children: List.generate(_bars, (bar) => SizedBox(width: project.stepsPerBar * 24.0, child: Center(child: Text('BAR ${bar + 1}', style: const TextStyle(fontSize: 10, color: Colors.white54)))))))),
          ]),
          const SizedBox(height: 8),
          for (var trackIndex = 0; trackIndex < project.tracks.length; trackIndex++) ...[
            Row(children: [
              SizedBox(width: 82, child: Text(project.tracks[trackIndex].name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
              Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: totalSteps * 24.0, child: Row(children: List.generate(totalSteps, (step) {
                final clips = project.clips.where((item) =>
                  item.trackIndex == trackIndex &&
                  step >= item.startStep &&
                  step < item.startStep + item.lengthSteps).toList();
                final clip = clips.isEmpty ? null : clips.first;
                final start = clip != null && clip.startStep == step;
                return Expanded(child: GestureDetector(
                  onTap: () {
                    if (clip == null) {
                      project.clips.add(BeatClip(trackIndex: trackIndex, startStep: step));
                    } else if (start) {
                      project.clips.remove(clip);
                    }
                    setState(() {});
                    widget.onChanged();
                  },
                  onLongPress: () {
                    if (clip != null) {
                      project.clips.remove(clip);
                      setState(() {});
                      widget.onChanged();
                    }
                  },
                  child: Container(
                    height: 42,
                    margin: const EdgeInsets.all(0.7),
                    decoration: BoxDecoration(
                      color: clip == null ? (step % project.stepsPerBar == 0 ? Colors.white12 : const Color(0xFF1D1D2A)) : Color(project.tracks[trackIndex].color).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                    ),
                    child: start ? const Center(child: Icon(Icons.play_arrow, size: 12, color: Color(0xFF171722))) : null,
                  ),
                ));
              }))))),
            ]),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 16),
          Text('${project.clips.length} CLIPS', style: const TextStyle(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () { setState(project.clips.clear); widget.onChanged(); },
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('CLEAR ARRANGEMENT'),
          ),
        ],
      ),
    );
  }
}

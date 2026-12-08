import 'package:flutter/material.dart';
import '../../audio/audio_engine.dart';

class MixerScreen extends StatefulWidget {
  const MixerScreen({super.key, required this.audio});
  final AudioEngine audio;

  @override
  State<MixerScreen> createState() => _MixerScreenState();
}

class _MixerScreenState extends State<MixerScreen> {
  double _master = 0.7;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('MIXER')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('MASTER BUS', style: TextStyle(letterSpacing: 1.5, color: Color(0xFFBDAAFF), fontWeight: FontWeight.bold)),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF171722), borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.volume_up_outlined),
              const SizedBox(width: 12),
              const Expanded(child: Text('Master output')),
              Text('${(_master * 100).round()}%'),
            ]),
            Slider(value: _master, onChanged: (value) {
              setState(() => _master = value);
              widget.audio.setMasterGain(value);
            }),
          ]),
        ),
        const SizedBox(height: 18),
        const Text('Track channel levels are controlled in the Step Sequencer. Per-track routing, EQ, compression, sends and metering are planned for the mixer milestone.',
          style: TextStyle(color: Colors.white60, height: 1.5)),
      ],
    ),
  );
}

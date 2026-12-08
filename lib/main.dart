import 'dart:ffi' as ffi;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'domain/project.dart';
import 'features/sequencer/sequencer_screen.dart';
import 'features/piano_roll/piano_roll_screen.dart';

void main() => runApp(const ProviderScope(child: BeatStudioApp()));

final audioEngineProvider = Provider<AudioEngine>((ref) => AudioEngine());

class AudioEngine {
  ffi.DynamicLibrary? _library;
  late final int Function() _start;
  late final int Function() _stop;
  late final int Function() _isRunning;
  String? error;

  AudioEngine() {
    try {
      _library = ffi.DynamicLibrary.open('libbeatstudio_audio.so');
      _start = _library!.lookupFunction<ffi.Int32 Function(), int Function()>('bs_audio_start');
      _stop = _library!.lookupFunction<ffi.Int32 Function(), int Function()>('bs_audio_stop');
      _isRunning = _library!.lookupFunction<ffi.Int32 Function(), int Function()>('bs_audio_is_running');
    } catch (e) {
      error = 'Native audio is not available in this build: $e';
    }
  }

  bool get available => _library != null;
  bool get isRunning => available && _isRunning() == 1;
  bool start() => available && _start() == 0;
  bool stop() => available && _stop() == 0;
}

class BeatStudioApp extends StatelessWidget {
  const BeatStudioApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BeatStudio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF9B7BFF), brightness: Brightness.dark),
          scaffoldBackgroundColor: const Color(0xFF0B0B12),
          useMaterial3: true,
        ),
        home: const StudioHome(),
      );
}

class StudioHome extends ConsumerStatefulWidget {
  const StudioHome({super.key});
  @override
  ConsumerState<StudioHome> createState() => _StudioHomeState();
}

class _StudioHomeState extends ConsumerState<StudioHome> {
  bool _running = false;
  int _selectedTab = 0;
  double _tempo = 120;
  late BeatProject _project = BeatProject();

  @override
  Widget build(BuildContext context) {
    final engine = ref.read(audioEngineProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('BEATSTUDIO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
        actions: [IconButton(onPressed: () => _showProjectJson(context, _project), icon: const Icon(Icons.data_object_outlined))],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF292044), Color(0xFF151522)]),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('YOUR CREATIVE SPACE', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.5, fontSize: 11)),
                const SizedBox(height: 8),
                const Text('Make something\nthat moves.', style: TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: FilledButton.icon(
                    onPressed: engine.available ? () {
                      final ok = _running ? engine.stop() : engine.start();
                      setState(() => _running = ok && !_running);
                    } : null,
                    icon: Icon(_running ? Icons.stop_rounded : Icons.play_arrow_rounded),
                    label: Text(_running ? 'STOP AUDIO' : 'TEST AUDIO'),
                  )),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(onPressed: () => setState(() { _project = BeatProject(); _tempo = 120; }), icon: const Icon(Icons.add), label: const Text('NEW')),
                ]),
                if (!engine.available) ...[
                  const SizedBox(height: 12),
                  Text(engine.error ?? 'Audio engine unavailable', style: const TextStyle(color: Colors.orangeAccent, fontSize: 12)),
                ],
              ]),
            ),
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('SESSION CONTROL', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
              Text('${_tempo.round()} BPM', style: const TextStyle(color: Color(0xFFBDAAFF), fontWeight: FontWeight.bold)),
            ]),
            Slider(value: _tempo, min: 60, max: 200, divisions: 140, onChanged: (v) => setState(() { _tempo = v; _project.tempo = v; })),
            const SizedBox(height: 12),
            const Text('WORKSPACE', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.35,
              children: [
                _WorkspaceCard(icon: Icons.grid_on_rounded, title: 'Step Sequencer', subtitle: 'Build your rhythm', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SequencerScreen(project: _project, onChanged: () => setState(() {}))))),
                _WorkspaceCard(icon: Icons.piano_rounded, title: 'Piano Roll', subtitle: 'Compose melodies', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PianoRollScreen(project: _project, onChanged: () => setState(() {}))))),
                _WorkspaceCard(icon: Icons.graphic_eq_rounded, title: 'Instruments', subtitle: 'Shape your sound', onTap: () => _showComingSoon(context, 'Instruments')),
                _WorkspaceCard(icon: Icons.tune_rounded, title: 'Mixer', subtitle: 'Mix your tracks', onTap: () => _showComingSoon(context, 'Mixer')),
              ],
            ),
            const SizedBox(height: 20),
            const Text('M002–M003 · PROJECT + SEQUENCER', style: TextStyle(color: Colors.white54, fontSize: 11, letterSpacing: 1.2)),
            const SizedBox(height: 6),
            const Text('Project model, editable drum patterns and track level controls are now in place. Native sample playback and the remaining production tools are still under development.', style: TextStyle(color: Colors.white60, height: 1.45)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) => setState(() => _selectedTab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Studio'),
          NavigationDestination(icon: Icon(Icons.folder_open_outlined), label: 'Projects'),
          NavigationDestination(icon: Icon(Icons.library_music_outlined), label: 'Sounds'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFF171722), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: const Color(0xFFBDAAFF), size: 25),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ]),
      ));
}

void _showComingSoon(BuildContext context, String feature) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$feature is planned for a later milestone.')));
}

void _showProjectJson(BuildContext context, BeatProject project) {
  showDialog<void>(context: context, builder: (context) => AlertDialog(
    title: const Text('Project data'),
    content: SingleChildScrollView(child: SelectableText(project.encode())),
    actions: [
      TextButton(onPressed: () async { await Clipboard.setData(ClipboardData(text: project.encode())); if (context.mounted) Navigator.pop(context); }, child: const Text('COPY JSON')),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('CLOSE')),
    ],
  ));
}

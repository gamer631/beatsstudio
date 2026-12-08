import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'audio/audio_engine.dart';
import 'domain/project.dart';
import 'features/sequencer/sequencer_screen.dart';
import 'features/arrangement/arrangement_screen.dart';
import 'features/piano_roll/piano_roll_screen.dart';
import 'features/instruments/instrument_screen.dart';
import 'features/mixer/mixer_screen.dart';
import 'services/project_storage.dart';
import 'services/wav_exporter.dart';

void main() => runApp(const ProviderScope(child: BeatStudioApp()));

final audioEngineProvider = Provider<AudioEngine>((ref) => AudioEngine());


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

class _StudioHomeState extends ConsumerState<StudioHome> with WidgetsBindingObserver {
  bool _running = false;
  int _selectedTab = 0;
  double _tempo = 120;
  late BeatProject _project = BeatProject();
  final ProjectStorage _storage = ProjectStorage();
  final WavExporter _exporter = WavExporter();
  bool _busy = false;
  String _lastSnapshot = BeatProject().encode();
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  Timer? _autosaveTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _autosaveTimer?.cancel();
      _storage.save(_project);
    }
  }

  void _onProjectChanged() {
    final snapshot = _project.encode();
    if (snapshot != _lastSnapshot) {
      _undoStack.add(_lastSnapshot);
      if (_undoStack.length > 50) _undoStack.removeAt(0);
      _redoStack.clear();
      _lastSnapshot = snapshot;
    }
    if (mounted) setState(() {});
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 1200), () {
      _storage.save(_project);
    });
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_project.encode());
    _project = BeatProject.decode(_undoStack.removeLast());
    _lastSnapshot = _project.encode();
    _tempo = _project.tempo;
    setState(() {});
    _onProjectChanged();
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_project.encode());
    _project = BeatProject.decode(_redoStack.removeLast());
    _lastSnapshot = _project.encode();
    _tempo = _project.tempo;
    setState(() {});
    _onProjectChanged();
  }

  Future<void> _saveProject() async {
    setState(() => _busy = true);
    try {
      final file = await _storage.save(_project);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved: ${file.uri.pathSegments.last}')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $error')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _loadProject() async {
    try {
      final files = await _storage.list();
      if (!mounted) return;
      if (files.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No saved projects yet.')));
        return;
      }
      final selected = await showDialog<File>(context: context, builder: (dialogContext) => AlertDialog(
        title: const Text('OPEN PROJECT'),
        content: SizedBox(width: double.maxFinite, child: ListView(shrinkWrap: true, children: files.map((file) => ListTile(
          leading: const Icon(Icons.audio_file_outlined),
          title: Text(file.uri.pathSegments.last.replaceAll('.beatstudio.json', '')),
          onTap: () => Navigator.pop(dialogContext, file),
        )).toList())),
      ));
      if (selected == null || !mounted) return;
      final loaded = await _storage.load(selected);
      setState(() { _project = loaded; _tempo = loaded.tempo; _undoStack.clear(); _redoStack.clear(); _lastSnapshot = loaded.encode(); });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Opened ${loaded.name}')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Open failed: $error')));
    }
  }

  Future<void> _exportWav() async {
    setState(() => _busy = true);
    try {
      final file = await _exporter.export(_project, bars: 4);
      if (!mounted) return;
      await Share.shareXFiles([XFile(file.path)], text: 'BeatStudio WAV export: ${_project.name}');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $error')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.read(audioEngineProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('BEATSTUDIO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
        actions: [
          IconButton(tooltip: 'Undo', onPressed: _undoStack.isEmpty ? null : _undo, icon: const Icon(Icons.undo)),
          IconButton(tooltip: 'Redo', onPressed: _redoStack.isEmpty ? null : _redo, icon: const Icon(Icons.redo)),
          IconButton(tooltip: 'Open project', onPressed: _busy ? null : _loadProject, icon: const Icon(Icons.folder_open)),
          IconButton(tooltip: 'Save project', onPressed: _busy ? null : _saveProject, icon: const Icon(Icons.save_outlined)),
          PopupMenuButton<String>(onSelected: (value) { if (value == 'wav') _exportWav(); if (value == 'json') _showProjectJson(context, _project); }, itemBuilder: (_) => const [PopupMenuItem(value: 'wav', child: Text('Export 4 bars to WAV')), PopupMenuItem(value: 'json', child: Text('View project JSON'))]),
        ],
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
                      final ok = _running
                          ? (engine.setTestTone(false) && engine.stop())
                          : (engine.start() && engine.setTestTone(true));
                      setState(() => _running = ok);
                    } : null,
                    icon: Icon(_running ? Icons.stop_rounded : Icons.play_arrow_rounded),
                    label: Text(_running ? 'STOP AUDIO' : 'TEST AUDIO'),
                  )),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(onPressed: () { setState(() { _project = BeatProject(); _tempo = 120; _undoStack.clear(); _redoStack.clear(); _lastSnapshot = _project.encode(); }); _onProjectChanged(); }, icon: const Icon(Icons.add), label: const Text('NEW')),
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
            Slider(value: _tempo, min: 60, max: 200, divisions: 140, onChanged: (v) { setState(() { _tempo = v; _project.tempo = v; }); _onProjectChanged(); }),
            const SizedBox(height: 12),
            const Text('WORKSPACE', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.35,
              children: [
                _WorkspaceCard(icon: Icons.grid_on_rounded, title: 'Step Sequencer', subtitle: 'Build your rhythm', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SequencerScreen(project: _project, audio: engine, onChanged: _onProjectChanged)))),
                _WorkspaceCard(icon: Icons.piano_rounded, title: 'Piano Roll', subtitle: 'Compose melodies', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PianoRollScreen(project: _project, audio: engine, onChanged: () => setState(() {}))))),
                _WorkspaceCard(icon: Icons.graphic_eq_rounded, title: 'Instruments', subtitle: 'Shape your sound', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InstrumentScreen(audio: engine)))),
                _WorkspaceCard(icon: Icons.tune_rounded, title: 'Mixer', subtitle: 'Mix your tracks', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MixerScreen(audio: engine)))),
              ],
            ),
            const SizedBox(height: 20),
            const Text('M002–M003 · PROJECT + SEQUENCER', style: TextStyle(color: Colors.white54, fontSize: 11, letterSpacing: 1.2)),
            const SizedBox(height: 6),
            const Text('Edit patterns and melodies, play a polyphonic synth, save projects locally, and render a four-bar WAV mix. Sample libraries, advanced effects and multitrack recording remain in development.', style: TextStyle(color: Colors.white60, height: 1.45)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) {
          setState(() => _selectedTab = 0);
          if (i == 1) _loadProject();
          if (i == 2) Navigator.push(context, MaterialPageRoute(builder: (_) => InstrumentScreen(audio: engine)));
          if (i == 3) showAboutDialog(context: context, applicationName: 'BeatStudio', applicationVersion: '0.1.0', children: const [Text('An Android-first music creation studio. Built with Flutter, C++ and Oboe.')]);
        },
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

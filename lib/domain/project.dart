import 'dart:convert';

class BeatProject {
  BeatProject({
    this.name = 'Untitled Beat',
    this.tempo = 120,
    this.beatsPerBar = 4,
    this.stepsPerBeat = 4,
    List<BeatTrack>? tracks,
  }) : tracks = tracks ?? BeatTrack.defaults();

  String name;
  double tempo;
  int beatsPerBar;
  int stepsPerBeat;
  final List<BeatTrack> tracks;

  int get stepsPerBar => beatsPerBar * stepsPerBeat;

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'name': name,
    'tempo': tempo,
    'beatsPerBar': beatsPerBar,
    'stepsPerBeat': stepsPerBeat,
    'tracks': tracks.map((track) => track.toJson()).toList(),
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory BeatProject.decode(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported BeatStudio project version.');
    }
    final rawTracks = json['tracks'] as List<dynamic>? ?? const [];
    return BeatProject(
      name: json['name'] as String? ?? 'Untitled Beat',
      tempo: (json['tempo'] as num?)?.toDouble() ?? 120,
      beatsPerBar: (json['beatsPerBar'] as num?)?.toInt() ?? 4,
      stepsPerBeat: (json['stepsPerBeat'] as num?)?.toInt() ?? 4,
      tracks: rawTracks.map((item) => BeatTrack.fromJson(item as Map<String, dynamic>)).toList(),
    );
  }
}

class BeatTrack {
  BeatTrack({required this.name, required this.color, List<bool>? steps, this.volume = 0.8, this.pan = 0})
      : steps = steps ?? List<bool>.filled(16, false);

  final String name;
  final int color;
  final List<bool> steps;
  double volume;
  double pan;

  static List<BeatTrack> defaults() => [
    BeatTrack(name: 'Kick', color: 0xFFB69CFF, steps: [true,false,false,false,true,false,false,false,true,false,false,false,true,false,false,false]),
    BeatTrack(name: 'Snare', color: 0xFFFF9E9E, steps: [false,false,false,false,true,false,false,false,false,false,false,false,true,false,false,false]),
    BeatTrack(name: 'Closed Hat', color: 0xFF80D9C5, steps: List<bool>.generate(16, (i) => i.isEven)),
    BeatTrack(name: 'Open Hat', color: 0xFFFFCE82),
  ];

  Map<String, Object?> toJson() => {
    'name': name, 'color': color, 'steps': steps, 'volume': volume, 'pan': pan,
  };

  factory BeatTrack.fromJson(Map<String, dynamic> json) => BeatTrack(
    name: json['name'] as String? ?? 'Track',
    color: json['color'] as int? ?? 0xFFB69CFF,
    steps: (json['steps'] as List<dynamic>? ?? const []).map((v) => v as bool).toList(),
    volume: (json['volume'] as num?)?.toDouble() ?? 0.8,
    pan: (json['pan'] as num?)?.toDouble() ?? 0,
  );
}

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/project.dart';

class ProjectStorage {
  Future<Directory> _directory() async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/BeatStudio/Projects');
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  Future<File> save(BeatProject project) async {
    final safeName = project.name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    final file = File('${(await _directory()).path}/${safeName.isEmpty ? 'Untitled' : safeName}.beatstudio.json');
    await file.writeAsString(project.encode(), flush: true);
    return file;
  }

  Future<List<File>> list() async {
    final directory = await _directory();
    final files = directory.listSync().whereType<File>()
      .where((file) => file.path.endsWith('.beatstudio.json')).toList();
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  Future<BeatProject> load(File file) async {
    final content = await file.readAsString();
    return BeatProject.decode(content);
  }

  Future<BeatProject?> loadLatest() async {
    final files = await list();
    if (files.isEmpty) return null;
    return load(files.first);
  }

  Future<File> exportJson(BeatProject project) async {
    final directory = await _directory();
    final file = File('${directory.parent.path}/${project.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')}.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(project.toJson()), flush: true);
    return file;
  }
}

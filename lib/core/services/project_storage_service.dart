import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/project_models.dart';

abstract class ProjectRepository {
  Future<List<Project>> loadProjects();
  Future<void> upsertProject(Project project);
  Future<void> deleteProject(String projectId);
}

class LocalJsonProjectRepository implements ProjectRepository {
  static const String _dirName = 'cctv_engineering_workbench';
  static const String _projectsSubdir = 'projects';

  Future<Directory> _getProjectsDirectory() async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory(
      '${supportDir.path}${Platform.pathSeparator}$_dirName${Platform.pathSeparator}$_projectsSubdir',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _projectFile(String projectId) async {
    final dir = await _getProjectsDirectory();
    final safeId = projectId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File('${dir.path}${Platform.pathSeparator}$safeId.json');
  }

  @override
  Future<List<Project>> loadProjects() async {
    final dir = await _getProjectsDirectory();
    final entities = await dir.list().toList();
    final projects = <Project>[];

    for (final entity in entities) {
      if (entity is! File) continue;
      if (!entity.path.endsWith('.json')) continue;
      if (entity.path.endsWith('.tmp')) continue;

      try {
        final raw = await entity.readAsString(encoding: utf8);
        if (raw.trim().isEmpty) continue;
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          projects.add(Project.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {
        // Битый или незавершённый файл не роняет загрузку остальных проектов
      }
    }

    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  @override
  Future<void> upsertProject(Project project) async {
    final file = await _projectFile(project.id);
    final tmpFile = File('${file.path}.tmp');
    final payload = const JsonEncoder.withIndent('  ').convert(project.toJson());

    await tmpFile.writeAsString(payload, encoding: utf8, flush: true);
    if (await file.exists()) {
      await file.delete();
    }
    await tmpFile.rename(file.path);
  }

  @override
  Future<void> deleteProject(String projectId) async {
    final file = await _projectFile(projectId);
    final tmpFile = File('${file.path}.tmp');

    if (await tmpFile.exists()) {
      await tmpFile.delete();
    }
    if (await file.exists()) {
      await file.delete();
    }
  }
}
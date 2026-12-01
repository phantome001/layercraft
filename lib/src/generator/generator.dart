import 'dart:io';

import 'package:path/path.dart' as p;

import 'manifest.dart';
import 'plan.dart';

/// Applies generation plans and protects user-modified files.
class LayercraftGenerator {
  const LayercraftGenerator();

  WriteResult apply(
    String root,
    GenerationPlan plan, {
    bool dryRun = false,
    bool force = false,
    bool regenerate = false,
  }) {
    _validatePaths(plan);
    final existing = plan.files
        .where((file) => File(p.join(root, file.path)).existsSync())
        .toList();
    if (existing.isNotEmpty && !force && !regenerate) {
      throw FileSystemException(
        'Files already exist. Use --force to overwrite generated files',
        existing.first.path,
      );
    }

    final previous = LayercraftManifest.read(root);
    final previousByPath = <String, ManifestEntry>{
      for (final entry in previous.entries) entry.path: entry,
    };
    if (regenerate) {
      for (final file in existing) {
        final entry = previousByPath[file.path];
        if (entry == null || !entry.matches(File(p.join(root, file.path)))) {
          if (!force) {
            throw FileSystemException(
              'File was changed outside layercraft. Review it or use --force',
              file.path,
            );
          }
        }
      }
    }

    if (dryRun) {
      return WriteResult(
        <String>[
          for (final file in plan.files)
            if (!_exists(root, file.path)) file.path
        ],
        <String>[for (final file in existing) file.path],
        const <String>[],
      );
    }

    final created = <String>[];
    final updated = <String>[];
    final backups = <String, List<int>>{};
    try {
      for (final generated in plan.files) {
        final file = File(p.join(root, generated.path));
        final wasPresent = file.existsSync();
        if (wasPresent) backups[generated.path] = file.readAsBytesSync();
        file.parent.createSync(recursive: true);
        final temporary = File('${file.path}.layercraft.tmp');
        temporary.writeAsStringSync(generated.contents, flush: true);
        temporary.renameSync(file.path);
        (wasPresent ? updated : created).add(generated.path);
      }
    } catch (_) {
      for (final path in created.reversed) {
        final file = File(p.join(root, path));
        if (file.existsSync()) file.deleteSync();
      }
      for (final entry in backups.entries) {
        File(p.join(root, entry.key))
            .writeAsBytesSync(entry.value, flush: true);
      }
      rethrow;
    }

    previous
        .merge(plan.files.map(
          (file) => ManifestEntry.fromContents(file.path, file.contents),
        ))
        .write(root);
    return WriteResult(created, updated, const <String>[]);
  }

  /// Removes only tracked, unmodified generated files.
  WriteResult clean(String root, {bool force = false, bool dryRun = false}) {
    final manifest = LayercraftManifest.read(root);
    final removed = <String>[];
    final skipped = <String>[];
    for (final entry in manifest.entries) {
      final file = File(p.join(root, entry.path));
      if (!file.existsSync()) continue;
      if (!force && !entry.matches(file)) {
        skipped.add(entry.path);
        continue;
      }
      removed.add(entry.path);
      if (!dryRun) {
        file.deleteSync();
        _removeEmptyParents(file.parent, root);
      }
    }
    if (!dryRun) {
      LayercraftManifest([
        for (final entry in manifest.entries)
          if (skipped.contains(entry.path)) entry,
      ]).write(root);
    }
    return WriteResult(removed, const <String>[], skipped);
  }

  bool _exists(String root, String path) =>
      File(p.join(root, path)).existsSync();

  void _validatePaths(GenerationPlan plan) {
    final seen = <String>{};
    for (final file in plan.files) {
      if (p.isAbsolute(file.path) ||
          file.path.contains('..') ||
          file.path.startsWith('/') ||
          file.path.contains('\\') ||
          !seen.add(file.path)) {
        throw FormatException(
            'Invalid or duplicate generated path: ${file.path}');
      }
    }
  }

  void _removeEmptyParents(Directory directory, String root) {
    var current = directory;
    final rootPath = p.canonicalize(root);
    while (p.canonicalize(current.path) != rootPath &&
        current.existsSync() &&
        current.listSync().isEmpty) {
      current.deleteSync();
      current = current.parent;
    }
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// Records generated files and their original hashes.
class LayercraftManifest {
  const LayercraftManifest(this.entries);

  static const int templateVersion = 1;
  static const String relativePath = '.layercraft/manifest.json';

  final List<ManifestEntry> entries;

  static LayercraftManifest read(String root) {
    final file = File(p.join(root, relativePath));
    if (!file.existsSync()) return const LayercraftManifest(<ManifestEntry>[]);
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    if (json['templateVersion'] != templateVersion) {
      throw const FormatException(
        'This project uses an unsupported template version.',
      );
    }
    return LayercraftManifest([
      for (final item in json['files'] as List<dynamic>)
        ManifestEntry.fromJson(item as Map<String, dynamic>),
    ]);
  }

  void write(String root) {
    final file = File(p.join(root, relativePath));
    file.parent.createSync(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    file.writeAsStringSync('${encoder.convert(toJson())}\n');
  }

  LayercraftManifest merge(Iterable<ManifestEntry> replacements) {
    final byPath = <String, ManifestEntry>{
      for (final entry in entries) entry.path: entry,
      for (final entry in replacements) entry.path: entry,
    };
    return LayercraftManifest(byPath.values.toList()..sort());
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'templateVersion': templateVersion,
        'files': entries.map((entry) => entry.toJson()).toList(),
      };
}

/// One generated file tracked by the manifest.
class ManifestEntry implements Comparable<ManifestEntry> {
  const ManifestEntry(this.path, this.sha256);

  factory ManifestEntry.fromContents(String path, String contents) =>
      ManifestEntry(path, sha256Hex(utf8.encode(contents)));

  factory ManifestEntry.fromJson(Map<String, dynamic> json) =>
      ManifestEntry(json['path'] as String, json['sha256'] as String);

  final String path;
  final String sha256;

  bool matches(File file) =>
      file.existsSync() && sha256Hex(file.readAsBytesSync()) == sha256;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'path': path,
        'sha256': sha256,
      };

  @override
  int compareTo(ManifestEntry other) => path.compareTo(other.path);
}

String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

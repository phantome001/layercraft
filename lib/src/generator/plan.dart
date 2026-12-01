/// One file in a generation plan.
class GeneratedFile {
  const GeneratedFile(this.path, this.contents);

  /// Project-relative POSIX path.
  final String path;
  final String contents;
}

/// An immutable list of files that can be previewed before writing.
class GenerationPlan {
  const GenerationPlan(this.kind, this.name, this.files);

  final String kind;
  final String name;
  final List<GeneratedFile> files;
}

/// Files actually changed by a write operation.
class WriteResult {
  const WriteResult(this.created, this.updated, this.skipped);

  final List<String> created;
  final List<String> updated;
  final List<String> skipped;

  int get count => created.length + updated.length;
}

import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import 'generator/generator.dart';
import 'generator/plan.dart';
import 'templates/v1/clean_bloc_templates.dart';

/// Runs the layercraft command-line interface.
Future<int> runLayercraft(List<String> arguments) async {
  final runner = CommandRunner<int>(
    'layercraft',
    'Generate versioned Clean Architecture and BLoC code.',
  )
    ..addCommand(CreateAppCommand())
    ..addCommand(GenerateCommand())
    ..addCommand(CleanCommand())
    ..addCommand(RegenerateCommand());
  try {
    return await runner.run(arguments) ?? 0;
  } on UsageException catch (error) {
    stderr.writeln(error.message);
    stderr.writeln(error.usage);
    return 64;
  } on FormatException catch (error) {
    stderr.writeln('✖ ${error.message}');
    return 64;
  } on FileSystemException catch (error) {
    stderr.writeln('✖ ${error.message}');
    if (error.path != null) stderr.writeln('  ${error.path}');
    return 1;
  }
}

class CreateAppCommand extends Command<int> {
  CreateAppCommand() {
    argParser
      ..addOption('architecture', defaultsTo: 'clean', allowed: ['clean'])
      ..addOption('state', defaultsTo: 'bloc', allowed: ['bloc'])
      ..addFlag('dry-run', negatable: false)
      ..addFlag('force', negatable: false);
  }

  @override
  String get name => 'create';
  @override
  String get description => 'Create a Clean Architecture Flutter app.';

  @override
  Future<int> run() async {
    if (argResults!.rest.length != 2 || argResults!.rest.first != 'app') {
      usageException('Usage: layercraft create app <name>');
    }
    final name = argResults!.rest[1];
    final root = p.normalize(p.join(Directory.current.path, name));
    return _write(
      root,
      const CleanBlocTemplatesV1().createApp(name),
      dryRun: argResults!['dry-run'] as bool,
      force: argResults!['force'] as bool,
    );
  }
}

class GenerateCommand extends Command<int> {
  GenerateCommand() {
    addSubcommand(_ComponentCommand('feature'));
    addSubcommand(_ComponentCommand('bloc'));
    addSubcommand(_ComponentCommand('usecase'));
    addSubcommand(_ComponentCommand('repository'));
  }

  @override
  String get name => 'generate';
  @override
  List<String> get aliases => const ['g'];
  @override
  String get description => 'Generate a feature or component.';
}

class _ComponentCommand extends Command<int> {
  _ComponentCommand(this.component) {
    argParser
      ..addOption('architecture', defaultsTo: 'clean', allowed: ['clean'])
      ..addOption('state', defaultsTo: 'bloc', allowed: ['bloc'])
      ..addFlag('dry-run', negatable: false)
      ..addFlag('force', negatable: false);
  }

  final String component;

  @override
  String get name => component;
  @override
  String get description => 'Generate a $component.';

  @override
  Future<int> run() async {
    if (argResults!.rest.length != 1) {
      usageException('Usage: layercraft generate $component <name>');
    }
    _requireProject(Directory.current.path);
    final name = argResults!.rest.single;
    const templates = CleanBlocTemplatesV1();
    final plan = switch (component) {
      'feature' => templates.feature(
          name,
          packageName: _packageName(Directory.current.path),
        ),
      'bloc' => templates.bloc(name),
      'usecase' => templates.usecase(name),
      'repository' => templates.repository(name),
      _ => throw StateError('Unknown component'),
    };
    return _write(
      Directory.current.path,
      plan,
      dryRun: argResults!['dry-run'] as bool,
      force: argResults!['force'] as bool,
    );
  }
}

class CleanCommand extends Command<int> {
  CleanCommand() {
    argParser
      ..addFlag('dry-run', negatable: false)
      ..addFlag('force', negatable: false);
  }

  @override
  String get name => 'clean';
  @override
  String get description => 'Remove only tracked generated files.';

  @override
  Future<int> run() async {
    final result = const LayercraftGenerator().clean(
      Directory.current.path,
      dryRun: argResults!['dry-run'] as bool,
      force: argResults!['force'] as bool,
    );
    _printResult(result,
        dryRun: argResults!['dry-run'] as bool, verb: 'remove');
    return result.skipped.isEmpty ? 0 : 1;
  }
}

class RegenerateCommand extends Command<int> {
  RegenerateCommand() {
    argParser
      ..addFlag('dry-run', negatable: false)
      ..addFlag('force', negatable: false);
  }

  @override
  String get name => 'regenerate';
  @override
  String get description => 'Regenerate a feature after checking user edits.';

  @override
  Future<int> run() async {
    if (argResults!.rest.length != 2 || argResults!.rest.first != 'feature') {
      usageException('Usage: layercraft regenerate feature <name>');
    }
    _requireProject(Directory.current.path);
    final name = argResults!.rest[1];
    final plan = const CleanBlocTemplatesV1().feature(
      name,
      packageName: _packageName(Directory.current.path),
    );
    final generator = const LayercraftGenerator();
    final result = generator.apply(
      Directory.current.path,
      plan,
      dryRun: argResults!['dry-run'] as bool,
      force: argResults!['force'] as bool,
      regenerate: true,
    );
    _printResult(result,
        dryRun: argResults!['dry-run'] as bool, verb: 'regenerate');
    return 0;
  }
}

Future<int> _write(
  String root,
  GenerationPlan plan, {
  required bool dryRun,
  required bool force,
}) {
  final result = const LayercraftGenerator().apply(
    root,
    plan,
    dryRun: dryRun,
    force: force,
  );
  _printResult(result, dryRun: dryRun, verb: 'generate');
  return Future.value(0);
}

void _requireProject(String root) {
  if (!File(p.join(root, 'pubspec.yaml')).existsSync()) {
    throw const FormatException(
        'Run this command from a Flutter project root.');
  }
}

String _packageName(String root) {
  final contents = File(p.join(root, 'pubspec.yaml')).readAsStringSync();
  final match = RegExp(r'^name:\s*([a-z][a-z0-9_]*)\s*$', multiLine: true)
      .firstMatch(contents);
  if (match == null) throw const FormatException('Invalid package name.');
  return match.group(1)!;
}

void _printResult(
  WriteResult result, {
  required bool dryRun,
  required String verb,
}) {
  final removing = verb == 'remove';
  for (final path in result.created) {
    final action = removing
        ? (dryRun ? 'Would remove' : 'Removed')
        : (dryRun ? 'Would create' : 'Created');
    stdout.writeln('$action $path');
  }
  for (final path in result.updated) {
    stdout.writeln('${dryRun ? 'Would update' : 'Updated'} $path');
  }
  for (final path in result.skipped) {
    stdout.writeln('Skipped user-modified $path');
  }
  stdout.writeln(
      '✔ ${dryRun ? 'Preview' : 'Completed'}: ${result.count} files to $verb');
}

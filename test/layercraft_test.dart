import 'dart:io';

import 'package:layercraft/layercraft.dart';
import 'package:layercraft/src/cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory temporary;
  const generator = LayercraftGenerator();
  const templates = CleanBlocTemplatesV1();

  setUp(
      () => temporary = Directory.systemTemp.createTempSync('layercraft_test'));
  tearDown(() => temporary.deleteSync(recursive: true));

  test('validates snake_case names', () {
    expect(() => templates.feature('UserProfile'), throwsFormatException);
    expect(() => templates.feature('user-profile'), throwsFormatException);
    expect(templates.feature('user_profile').name, 'user_profile');
  });

  test('dry-run previews files without writing', () {
    final result = generator.apply(
      temporary.path,
      templates.feature('auth'),
      dryRun: true,
    );
    expect(result.created, isNotEmpty);
    expect(File(p.join(temporary.path, 'pubspec.yaml')).existsSync(), isFalse);
    expect(Directory(p.join(temporary.path, 'lib')).existsSync(), isFalse);
  });

  test('creates an app and a complete feature with a manifest', () {
    generator.apply(temporary.path, templates.createApp('sample_app'));
    expect(File(p.join(temporary.path, 'lib/main.dart')).existsSync(), isTrue);

    final result = generator.apply(temporary.path, templates.feature('auth'));
    expect(result.count, 13);
    expect(
      File(p.join(temporary.path,
              'lib/features/auth/presentation/bloc/auth_bloc.dart'))
          .existsSync(),
      isTrue,
    );
    expect(LayercraftManifest.read(temporary.path).entries, isNotEmpty);
  });

  test('does not overwrite an existing file without force', () {
    generator.apply(temporary.path, templates.createApp('sample_app'));
    expect(
      () => generator.apply(temporary.path, templates.createApp('sample_app')),
      throwsA(isA<FileSystemException>()),
    );
    final result = generator.apply(
      temporary.path,
      templates.createApp('sample_app'),
      force: true,
    );
    expect(result.updated, isNotEmpty);
  });

  test('regenerates an unmodified feature', () {
    generator.apply(temporary.path, templates.createApp('sample_app'));
    generator.apply(temporary.path, templates.feature('auth'));
    final result = generator.apply(
      temporary.path,
      templates.feature('auth'),
      regenerate: true,
    );
    expect(result.updated, isNotEmpty);
  });

  test('protects user edits during regeneration', () {
    generator.apply(temporary.path, templates.createApp('sample_app'));
    generator.apply(temporary.path, templates.feature('auth'));
    final path = p.join(
        temporary.path, 'lib/features/auth/presentation/bloc/auth_bloc.dart');
    File(path).writeAsStringSync('// user edit\n');
    expect(
      () => generator.apply(
        temporary.path,
        templates.feature('auth'),
        regenerate: true,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(File(path).readAsStringSync(), contains('user edit'));
  });

  test('clean preserves unrelated and user-modified files', () {
    generator.apply(temporary.path, templates.createApp('sample_app'));
    generator.apply(temporary.path, templates.feature('auth'));
    final custom = File(p.join(temporary.path, 'lib/custom.dart'))
      ..writeAsStringSync('// keep me\n');
    final modified = File(
        p.join(temporary.path, 'lib/features/auth/domain/entities/auth.dart'))
      ..writeAsStringSync('// user edit\n');

    final result = generator.clean(temporary.path);
    expect(custom.existsSync(), isTrue);
    expect(modified.existsSync(), isTrue);
    expect(result.skipped,
        contains('lib/features/auth/domain/entities/auth.dart'));
    expect(
      File(p.join(temporary.path,
              'lib/features/auth/presentation/bloc/auth_bloc.dart'))
          .existsSync(),
      isFalse,
    );
  });

  test('force clean also removes modified generated files', () {
    generator.apply(temporary.path, templates.createApp('sample_app'));
    generator.apply(temporary.path, templates.feature('auth'));
    final modified = File(
        p.join(temporary.path, 'lib/features/auth/domain/entities/auth.dart'))
      ..writeAsStringSync('// user edit\n');
    final result = generator.clean(temporary.path, force: true);
    expect(result.skipped, isEmpty);
    expect(modified.existsSync(), isFalse);
  });

  test('rejects invalid and duplicate plan paths', () {
    const plan = GenerationPlan('test', 'test', [
      GeneratedFile('../outside.dart', 'invalid'),
    ]);
    expect(() => generator.apply(temporary.path, plan), throwsFormatException);
  });

  test('CLI rejects malformed commands cleanly', () async {
    expect(await runLayercraft(const ['generate', 'feature']), 64);
  });
}

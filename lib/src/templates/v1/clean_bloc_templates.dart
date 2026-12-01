import '../../generator/naming.dart';
import '../../generator/plan.dart';

/// Local, versioned Clean Architecture + BLoC templates.
class CleanBlocTemplatesV1 {
  const CleanBlocTemplatesV1();

  GenerationPlan createApp(String name) {
    requireSnakeCase(name, 'App name');
    final files = <GeneratedFile>[
      GeneratedFile('pubspec.yaml', '''
name: $name
description: A Flutter application structured with layercraft.
publish_to: none
version: 1.0.0+1
environment:
  sdk: '>=3.4.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
  flutter_bloc: ^9.1.1
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
flutter:
  uses-material-design: true
'''),
      const GeneratedFile(
        'analysis_options.yaml',
        'include: package:flutter_lints/flutter.yaml\n',
      ),
      GeneratedFile('lib/main.dart', '''
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'app/app.dart';

void main() => runApp(const ${pascalCase(name)}App());
'''),
      GeneratedFile('lib/app/app.dart', '''
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class ${pascalCase(name)}App extends StatelessWidget {
  const ${pascalCase(name)}App({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('layercraft app'))),
    );
  }
}
'''),
      const GeneratedFile(
        'lib/app/router.dart',
        '// Register application routes here as features are added.\n',
      ),
      const GeneratedFile(
        'lib/app/injection.dart',
        '// Register application dependencies here as features are added.\nvoid configureDependencies() {}\n',
      ),
      const GeneratedFile('lib/core/error/failure.dart', '''
class Failure implements Exception {
  const Failure(this.message);
  final String message;

  @override
  String toString() => 'Failure: \$message';
}
'''),
      const GeneratedFile('lib/core/usecase/usecase.dart', '''
abstract interface class UseCase<Result, Params> {
  Future<Result> call(Params params);
}
'''),
    ];
    return GenerationPlan('app', name, files);
  }

  GenerationPlan feature(String name, {String packageName = 'app'}) {
    requireSnakeCase(name, 'Feature name');
    return GenerationPlan('feature', name, <GeneratedFile>[
      ...bloc(name).files,
      ...repository(name).files,
      ...usecase(name).files,
      _file(name, 'data/datasources/${name}_data_source.dart', '''
abstract interface class ${pascalCase(name)}DataSource {
  const ${pascalCase(name)}DataSource();
}
'''),
      _file(name, 'data/models/${name}_model.dart', '''
import '../../domain/entities/$name.dart';

class ${pascalCase(name)}Model extends ${pascalCase(name)} {
  const ${pascalCase(name)}Model();
}
'''),
      _file(name, '${name}_bindings.dart', '''
import 'data/repositories/${name}_repository_impl.dart';
import 'domain/repositories/${name}_repository.dart';

class ${pascalCase(name)}Bindings {
  const ${pascalCase(name)}Bindings();

  ${pascalCase(name)}Repository createRepository() =>
      ${pascalCase(name)}RepositoryImpl();
}
'''),
      _file(name, 'presentation/${name}_routes.dart', '''
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'pages/${name}_page.dart';

abstract final class ${pascalCase(name)}Routes {
  static const String path = '/$name';

  static Route<void> route() => MaterialPageRoute<void>(
        settings: const RouteSettings(name: path),
        builder: (_) => const ${pascalCase(name)}Page(),
      );
}
'''),
      GeneratedFile('test/features/$name/domain/${name}_test.dart', '''
import 'package:flutter_test/flutter_test.dart';
import 'package:$packageName/features/$name/domain/entities/$name.dart';

void main() {
  test('${pascalCase(name)} entity can be constructed', () {
    expect(const ${pascalCase(name)}(), isA<${pascalCase(name)}>());
  });
}
'''),
    ]);
  }

  GenerationPlan bloc(String name) {
    requireSnakeCase(name, 'BLoC name');
    final pascal = pascalCase(name);
    return GenerationPlan('bloc', name, <GeneratedFile>[
      _file(name, 'presentation/bloc/${name}_event.dart', '''
sealed class ${pascal}Event {
  const ${pascal}Event();
}

final class ${pascal}Started extends ${pascal}Event {
  const ${pascal}Started();
}
'''),
      _file(name, 'presentation/bloc/${name}_state.dart', '''
sealed class ${pascal}State {
  const ${pascal}State();
}

final class ${pascal}Initial extends ${pascal}State {
  const ${pascal}Initial();
}
'''),
      _file(name, 'presentation/bloc/${name}_bloc.dart', '''
import 'package:flutter_bloc/flutter_bloc.dart';
import '${name}_event.dart';
import '${name}_state.dart';

class ${pascal}Bloc extends Bloc<${pascal}Event, ${pascal}State> {
  ${pascal}Bloc() : super(const ${pascal}Initial()) {
    on<${pascal}Started>(_onStarted);
  }

  Future<void> _onStarted(
    ${pascal}Started event,
    Emitter<${pascal}State> emit,
  ) async {}
}
'''),
      _file(name, 'presentation/pages/${name}_page.dart', '''
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/${name}_bloc.dart';

class ${pascal}Page extends StatelessWidget {
  const ${pascal}Page({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ${pascal}Bloc(),
      child: const Scaffold(body: SizedBox.shrink()),
    );
  }
}
'''),
    ]);
  }

  GenerationPlan repository(String name) {
    requireSnakeCase(name, 'Repository name');
    final pascal = pascalCase(name);
    return GenerationPlan('repository', name, <GeneratedFile>[
      _file(name, 'domain/entities/$name.dart', '''
class $pascal {
  const $pascal();
}
'''),
      _file(name, 'domain/repositories/${name}_repository.dart', '''
abstract interface class ${pascal}Repository {
  const ${pascal}Repository();
}
'''),
      _file(name, 'data/repositories/${name}_repository_impl.dart', '''
import '../../domain/repositories/${name}_repository.dart';

class ${pascal}RepositoryImpl implements ${pascal}Repository {
  const ${pascal}RepositoryImpl();
}
'''),
    ]);
  }

  GenerationPlan usecase(String name) {
    requireSnakeCase(name, 'Use case name');
    final pascal = pascalCase(name);
    return GenerationPlan('usecase', name, <GeneratedFile>[
      _file(name, 'domain/usecases/get_$name.dart', '''
import '../repositories/${name}_repository.dart';

class Get$pascal {
  const Get$pascal(this.repository);

  final ${pascal}Repository repository;
}
'''),
    ]);
  }

  GeneratedFile _file(String feature, String suffix, String contents) =>
      GeneratedFile('lib/features/$feature/$suffix', contents);
}

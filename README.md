# layercraft

A Dart CLI that scaffolds Flutter applications with **Clean Architecture + BLoC**, using local, versioned templates and a generation manifest.

`layercraft` is the engine for a larger framework: the same commands will later power VS Code and Android Studio context menus. The IDE integrations will call this engine rather than duplicate its logic.

## MVP status

Implemented:

- `create app` — Flutter app skeleton with Clean Architecture core directories.
- `generate feature` — 13 files covering data, domain, presentation, BLoC, bindings, routes and a test.
- `generate bloc`, `generate usecase`, `generate repository` — individual components.
- `--dry-run` — preview all paths without writing.
- `--force` — explicit overwrite permission.
- `regenerate feature` — refuses to overwrite user-modified generated files unless forced.
- `clean` — removes only files recorded in `.layercraft/manifest.json`; modified files are preserved and reported.
- Temporary-file writes and rollback of files created during a failed operation.

MVVM, additional state-management adapters, remote templates and IDE extensions are intentionally **not** in this MVP.

## Install for development

```shell
dart pub global activate --source path .
```

Then:

```shell
layercraft --help
```

## Create an application

```shell
layercraft create app my_app --architecture=clean --state=bloc
cd my_app
flutter pub get
```

The application contains `app`, `core/error` and `core/usecase` directories, plus a minimal Flutter entry point.

## Generate a feature

Run from the Flutter project root:

```shell
layercraft generate feature auth
```

This creates:

```text
lib/features/auth/
├── data/
│   ├── datasources/auth_data_source.dart
│   ├── models/auth_model.dart
│   └── repositories/auth_repository_impl.dart
├── domain/
│   ├── entities/auth.dart
│   ├── repositories/auth_repository.dart
│   └── usecases/get_auth.dart
├── presentation/
│   ├── bloc/auth_bloc.dart
│   ├── bloc/auth_event.dart
│   ├── bloc/auth_state.dart
│   ├── pages/auth_page.dart
│   └── auth_routes.dart
└── auth_bindings.dart

test/features/auth/domain/auth_test.dart
```

The generated code is a compiling skeleton, not an authentication implementation. Wire routes and dependency bindings into your application explicitly; the CLI does not silently rewrite application files.

Individual generators use the same naming rules:

```shell
layercraft generate bloc products
layercraft generate usecase products
layercraft generate repository products
```

## Preview and regenerate safely

```shell
layercraft generate feature products --dry-run
layercraft regenerate feature products
```

Every generated file is recorded with a SHA-256 hash in `.layercraft/manifest.json`. Regeneration compares the current file with that hash. If you edited it, the command stops instead of destroying your work:

```text
✖ File was changed outside layercraft. Review it or use --force
```

Use `--force` only when you intentionally want to replace those edits.

## Clean generated code

```shell
layercraft clean --dry-run
layercraft clean
```

Clean never deletes a whole feature directory blindly. It removes only tracked files whose hashes still match the template output. Modified files remain and are listed as skipped. `layercraft clean --force` also removes modified generated files.

## Template versioning

Templates live locally in `lib/src/templates/v1/`. The manifest records `templateVersion: 1`. A future incompatible template set gets a new version and an explicit migration path; updating the CLI must not silently reinterpret an old project.

## Architecture extension points

- `CleanBlocTemplatesV1` produces a `GenerationPlan`, not direct file writes.
- `LayercraftGenerator` handles previews, safe writes, hashes, manifests and cleanup.
- Future MVVM or other state-management templates can return plans through the same engine.
- Future IDE extensions should invoke the CLI and preserve identical validation and output.

## Verification

```shell
dart format .
dart analyze --fatal-infos
dart test
dart pub publish --dry-run
```

The test suite covers dry-run, app/feature generation, overwrite protection, regeneration hashes, clean behavior, invalid paths and CLI usage. A generated sample app is also verified with `flutter analyze --fatal-infos` and `flutter test` during development.

## License

MIT © 2026 Chebel Seif (phantome001).

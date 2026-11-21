# Repository Guidelines

## Project Structure & Module Organization

This Flutter application supports student enrollment and administrator workflows. `lib/main.dart` registers Provider state objects; `lib/app.dart` defines the application shell.

- `lib/screens/`: UI grouped into `auth/`, `student/`, `admin/`, and `profile/`.
- `lib/providers/`: `ChangeNotifier` state and loading/error handling.
- `lib/services/`: API operations; route HTTP calls through `lib/core/api_client.dart`.
- `lib/models/`: domain objects and JSON conversion.
- `lib/core/`: configuration, storage, exceptions, colors, and themes.
- `lib/widgets/`: reusable UI components.
- `android/`, `ios/`, `web/`, `linux/`, `macos/`, and `windows/`: platform runners and assets. Custom Flutter assets are not currently declared; register additions in `pubspec.yaml`.

## Build, Test, and Development Commands

Run commands from `enrollment-app/`. Use a Flutter SDK compatible with the Dart constraint `^3.11.5`.

- `flutter pub get`: install dependencies.
- `flutter run -d chrome`: launch the web app locally.
- `flutter run --dart-define=API_URL=http://10.0.2.2:8000/api`: connect an Android emulator to a host API.
- `flutter analyze`: check Dart code using `flutter_lints` from `analysis_options.yaml`.
- `dart format lib test`: format source and tests; omit `test` until that directory exists.
- `flutter test`: run tests once added.
- `flutter build web`: produce a release web build in `build/web/`.

## Coding Style & Naming Conventions

Use Dart formatting with two-space indentation. Name files `snake_case.dart`, classes `UpperCamelCase`, and members `lowerCamelCase`; prefix private members with `_`. Follow existing suffixes such as `_screen.dart`, `_provider.dart`, and `_service.dart`. Keep reusable styling in `lib/core/` and shared UI in `lib/widgets/`.

## Testing Guidelines

`flutter_test` is available, but no Dart `test/` suite or coverage threshold exists. Add tests under `test/`, mirroring `lib/` paths with `*_test.dart` filenames. Prioritize JSON parsing, provider state transitions, and authentication/enrollment widget behavior. Keep automated tests independent of a live API. Use `flutter test --coverage` when coverage reporting is needed.

## Commit & Pull Request Guidelines

The short Git history has no consistent commit format. Use concise, imperative subjects describing the change, such as `Fix enrollment status refresh`. PRs should explain behavior changes, link relevant issues, report validation, and include screenshots for UI changes. Mention API dependencies and configuration changes.

## Configuration & Security

`API_URL` defaults to `http://127.0.0.1:8000/api`; run the backend separately. Set `--dart-define=DEMO_LOGINS=false` to hide demo login shortcuts. Never commit tokens or private credentials; compile-time defines are not secret storage.

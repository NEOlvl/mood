# Mood development notes

## Toolchain

- Flutter: 3.50.1 stable, Dart 3.14.0.
- Android target: API 26+; iOS target: 15.0+.
- Application ID / bundle ID: `app.mood.reader`.

## Common commands

```sh
flutter pub get
flutter gen-l10n
dart run build_runner build
flutter analyze
flutter test
flutter build apk --debug
flutter build ios --debug --no-codesign
```

On this Windows machine the SDK was installed outside the repository at `C:\dev\mood-project\devkit\flutter`.

## Project conventions

- Layers live under `lib/presentation`, `lib/application`, `lib/domain` and `lib/data`.
- UI strings belong in `lib/l10n/app_ru.arb`; run `flutter gen-l10n` after editing them.
- Drift tables are in `lib/data/database/tables.dart`; run `dart run build_runner build` after schema changes.
- Do not use raw colors in screens. Use `MoodThemeTokens`, `ReaderThemeTokens` and `MoodLayoutTokens`.
- Direct dependency versions must be released at least 7 days before adoption; `pubspec.lock` is authoritative for reproducible installs.
- EPUB/FB2/PDF engine dependencies are intentionally deferred until their implementation stages.

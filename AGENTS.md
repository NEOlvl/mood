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
- Reader engines are implemented: foliate in `flutter_inappwebview` for EPUB/FB2/TXT, `pdfrx` (+ `tesseract_ocr` fallback) for PDF.

## Agent operating system

- Follow `.devin/rules/agent-operating-system.md` in every session. Canonical project playbooks live in `.devin/skills/`; invoke them when relevant rather than relying on memory. If slash invocation is unavailable, read the relevant `SKILL.md` directly.
- Use `context7-mcp` for current library/API documentation. Use `frontend-design` and `accessibility` as source checklists, applied through the Mood-specific project skills. Use `web-design-guidelines` only for `mood.html` or other actual web artifacts.
- Do not use `pyqt6-ui-development-rules` or `hi-i-m-devin` in this project unless explicitly asked about those skills.
- Treat every user correction as a defect in the development system, not only in the immediate output: invoke `mood-feedback-loop`, log the feedback, and improve the smallest appropriate rule, skill, test, or documentation artifact in the same turn unless the user says not to.

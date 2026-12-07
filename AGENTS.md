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
- Do not use raw colors for semantic roles (text, surfaces, accents, states) in screens. Use `MoodThemeTokens`, `ReaderThemeTokens` and `MoodLayoutTokens`. Decorative light effects are exempt by design and stay constant across themes: alpha shadows/sheens over bitmap covers (`mood_book_cover.dart`, `bookmark_card.dart` paper gradient) and the always-light moon/star bodies in `mood_launch_splash.dart`.
- Direct dependency versions must be released at least 7 days before adoption; `pubspec.lock` is authoritative for reproducible installs.
- Reader engines are implemented: foliate in `flutter_inappwebview` for EPUB/FB2/TXT, `pdfrx` (+ `tesseract_ocr` fallback) for PDF.

## Product stakeholders

- The end user and product owner is the developer's partner ("заказчица") — she tests the app and her feedback constitutes product requirements. Treat her reported issues and change requests as customer requirements, not casual suggestions: triage each as bug / product change / open question and confirm interpretation before large rework.

## Agent operating system

- Follow `.devin/rules/agent-operating-system.md` in every session. Canonical project playbooks live in `.devin/skills/`; invoke them when relevant rather than relying on memory. If slash invocation is unavailable, read the relevant `SKILL.md` directly.
- Use `context7-mcp` for current library/API documentation. Use `frontend-design` and `accessibility` as source checklists, applied through the Mood-specific project skills. Use `web-design-guidelines` only for `docs/prototype/mood.html` or other actual web artifacts.
- Do not use `pyqt6-ui-development-rules` or `hi-i-m-devin` in this project unless explicitly asked about those skills.
- Treat every user correction as a defect in the development system, not only in the immediate output: invoke `mood-feedback-loop`, log the feedback, and improve the smallest appropriate rule, skill, test, or documentation artifact in the same turn unless the user says not to.

## Android notes

- Emulator: AVD `mood_api34` (`%LOCALAPPDATA%\Android\Sdk\emulator\emulator.exe -avd mood_api34`). In Git Bash set `MSYS_NO_PATHCONV=1` before `adb push/shell` with `/sdcard/...` paths.
- Release signing: copy `upload-keystore.jks` and `key.properties` into `android/` (gitignored). The keystore is PKCS12, so `keyPassword` must equal `storePassword`.
- Launcher icons: only `IconAliasLight` (manifest default) and `IconAliasDark` exist. Never make the alias used for the first launch disabled at startup, or the task drops to the home screen.
- Intent filters deliberately keep `application/octet-stream` and `text/xml`: Android file managers frequently report EPUB/FB2 books under these generic MIME types because the OS lacks proper ebook mappings. Narrowing them would break the primary "open book from a file manager" flow — the breadth is load-bearing, not accidental. Every serious reader app (FBReader, Moon+) does the same. Do not narrow without testing "open with" for FB2 on a real file manager first.
- `allowBackup` is `false` (privacy policy: data stays on device; use the in-app backup export).

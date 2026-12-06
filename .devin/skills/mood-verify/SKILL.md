---
name: mood-verify
description: Choose and run the correct verification steps for Mood changes, then report evidence honestly
allowed-tools:
  - read
  - grep
  - glob
  - exec
triggers:
  - user
  - model
---

# Mood verification playbook

Use this before reporting completion of any non-trivial change.

## Command baseline

Useful commands from the project root:

```sh
flutter analyze
flutter test
flutter test test/<targeted_test>.dart
flutter gen-l10n
dart run build_runner build
flutter build apk --debug
```

On this Windows machine Flutter may be outside `PATH` at `C:\dev\mood-project\devkit\flutter`. Use the full executable path or add it to `PATH` when needed.

## Verification matrix

Choose the smallest meaningful set, but do not skip analysis for Dart changes.

| Change type | Required verification |
| --- | --- |
| Any Dart code | `flutter analyze` plus targeted tests for changed behavior |
| Bug fix | Regression test that failed before or a clear reproduction check, then targeted tests |
| UI/widget behavior | Widget tests; visual screenshot/golden/manual check when available |
| User-facing strings | Edit ARB, run `flutter gen-l10n`, then analyze/test affected UI |
| Drift schema/repository | `dart run build_runner build`, database/repository tests, migration reasoning |
| Import/parser/file handling | Unit tests with fixture/corpus coverage; include malformed/large/duplicate cases when relevant |
| EPUB/FB2 reader behavior | Reader tests plus realistic content verification when available |
| PDF behavior | PDF tests plus representative text/scanned PDF cases when available |
| Navigation flows | Widget/integration test covering source-aware back behavior and state restoration |
| Accessibility-sensitive UI | Semantics/text-scaling checks through `/mood-accessibility-review` |
| Agent instructions, skills, or `.devin`/`.agents` config | Validate `.devin` JSON/YAML frontmatter, inspect `.agents/skills` inventory and `skills-lock.json` when present, run `npx skills install --dry-run` to verify external skill copies match the lock, check skill discovery, and run `git diff --check` |
| Release-affecting change | Debug APK build if practical |

## Evidence rules

1. Run the verification before claiming success.
2. If a command fails, fix the failure when it is related. If it is pre-existing or unrelated, prove that with evidence and report it precisely.
3. Do not claim manual device, screen-reader, visual, or iOS verification unless it was actually performed.
4. Report what was run, what passed, what was not run, and any remaining risk.
5. If a user correction reveals missing verification, use `/mood-feedback-loop` and update this matrix or the relevant test coverage.

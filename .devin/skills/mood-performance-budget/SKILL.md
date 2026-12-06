---
name: mood-performance-budget
description: Protect Mood performance budgets for cold start, book opening, 60fps reading, large imports, isolates, rendering cost, database work, and memory use
allowed-tools:
  - read
  - grep
  - glob
  - exec
  - edit
triggers:
  - user
  - model
---

# Mood performance budget playbook

Use this skill when changing import/parsing, reader rendering, scrolling/paging, large-file handling, database access, app startup, or anything that may affect responsiveness.

## Product budgets

From the TZ:

- cold start ≤ 2 seconds;
- opening a book ≤ 1.5 seconds;
- 60 fps while paging/reading;
- books of 5+ MB must not block the UI.

Treat these as product requirements, not optional aspirations.

## Key performance rules

1. Heavy hashing, parsing, archive work, conversion, OCR, and file I/O must run outside the UI isolate where appropriate.
2. Do not make frame-time decisions based on emulator-only or debug-only measurements. Debug overhead is not a product baseline.
3. Reader performance includes both Dart and the WebView/JS boundary. Bridge chatter, repeated large payloads, and unnecessary style recalculation can be as harmful as Dart work.
4. PDF performance includes rendering, overlay rebuilds, text extraction, OCR cache behavior, and memory pressure.
5. Database migrations and queries must be bounded and indexed deliberately when data volume grows.
6. Avoid broad widget rebuilds; localize state updates and use immutable/const structures where idiomatic.
7. Do not regress privacy/offline behavior in the name of performance.

## Existing measurement assets

- `test/perf_benchmark_test.dart` measures worker-isolate costs for hashing, EPUB inspection, and FB2 conversion using a generated 5MB+ corpus.
- `tool/generate_corpus.py` generates required performance fixtures.
- Import architecture uses `compute`/`Isolate.run`; inspect `book_import_service.dart` before changing it.

## Workflow

1. Establish what is being measured: worker time, UI frame time, startup, book open, memory, or bridge throughput.
2. Reproduce with realistic data size. Small fixture success does not prove 5MB+ behavior.
3. Profile before optimizing when the bottleneck is uncertain.
4. Make the smallest change and measure again.
5. Add a regression test or benchmark when the cost model is deterministic enough.
6. Report units and environment honestly: debug/profile/release, emulator/device, fixture size, single run/repeated runs.

## Verification

```sh
flutter test test/perf_benchmark_test.dart
flutter analyze
```

For frame/startup/opening claims, use profile mode and preferably a physical device. Do not claim 60 fps or ≤1.5 s opening unless actually measured.

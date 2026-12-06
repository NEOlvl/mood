---
name: mood-import-formats
description: Work on Mood's book import pipeline for EPUB, FB2, PDF, and supported text formats, including metadata, covers, duplicates, malformed files, DRM errors, and isolate execution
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

# Mood import and formats playbook

Use this skill for file import, format detection, EPUB/FB2/PDF metadata, cover extraction, duplicate detection, conversion, malformed/DRM files, or import progress/errors.

## Key architecture

- Import orchestration: `lib/data/import/book_import_service.dart`
- Heavy inspection/parsing: `lib/data/import/book_import_worker.dart`
- TXT conversion: `lib/data/import/txt_to_epub.dart`
- FB2 conversion: `lib/data/reader/fb2_to_epub.dart`
- Corpus tests: `test/book_corpus_test.dart`
- Performance corpus: `test/perf_benchmark_test.dart`, `tool/generate_corpus.py`

## Invariants

1. Heavy hashing, parsing, conversion, and archive work run in isolates (`compute`/`Isolate.run`) and must not block the UI.
2. SHA-256 content hash is the duplicate key. Duplicate detection happens before destructive or expensive final import steps.
3. Import progress must be understandable: hashing, parsing, copying/converting, saving, done/failed/duplicate.
4. Errors must be specific and localized: unsupported format, corrupted file, DRM protection, I/O failure.
5. Failed imports clean up partially copied book/cover/temp files. Do not leave orphan artifacts when a controlled failure occurs.
6. EPUB spine/section counts are not rendered page counts. Reflowable page count depends on viewport and typography.
7. Cover extraction failure must not reject the book; use the designed fallback cover path.
8. Imported files remain local/private. No network dependency and no analytics.

## Format-specific notes

- **EPUB:** validate ZIP/container/OPF structure; detect non-font encryption as DRM; tolerate missing cover/TOC when the format permits it.
- **FB2:** handle encodings such as windows-1251, Cyrillic metadata, missing description, and conversion into the EPUB reader pipeline.
- **PDF:** metadata is limited; page count can be real because PDF pages are fixed, unlike reflowable formats.
- **TXT:** if supported by the current code path, conversion to EPUB keeps pagination/search/bookmarks/themes on the same pipeline. Do not regress that architecture.

## Verification

Use corpus tests before inventing ad-hoc fixtures:

```sh
flutter test test/book_corpus_test.dart
flutter test test/book_import_service_test.dart
flutter test test/book_import_worker_test.dart
flutter test test/perf_benchmark_test.dart
flutter analyze
```

When changing malformed/DRM behavior, test both the error code and the user-visible Russian message. When changing large-file behavior, use `/mood-performance-budget` as well.

---
name: mood-pdf-engine
description: Work on Mood's pdfrx PDF reader, including page locations, normalized selection rects, text layer, OCR fallback, outlines, search, highlights, and reader themes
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

# Mood PDF engine playbook

Use this skill for PDF rendering, selection, search, OCR, outlines, page locations, highlight geometry, pdfrx integration, or PDF-specific reader behavior.

## Key architecture

- Interface: `lib/application/reader/pdf_engine.dart`
- Location model: `lib/application/reader/pdf_location.dart`
- Main implementation: `lib/data/reader/pdfrx_pdf_engine.dart`
- Geometry: `lib/data/reader/pdf_geometry.dart`
- OCR: `lib/data/reader/pdf_ocr_service.dart`
- Tests and fixtures: `test/pdf_reader_test.dart`, `test/pdf_geometry_test.dart`, `test/pdf_ocr_service_test.dart`, `test/fixtures/pdfs/`

## Invariants

1. **PDF location = 1-based page plus normalized page rectangles.** Do not use EPUB CFI concepts for PDF.
2. **PDF does not reflow.** Font size and serif/font-family controls do not apply to PDF content; themes affect the reader environment/overlays according to the current design.
3. **Do not repaint or alter the scanned page for OCR.** OCR is an analysis/search layer only; the user still sees the original scan.
4. **Validate input early.** Missing, empty, non-PDF-signature, and timed-out documents must produce controlled `PdfEngineException` errors, not hangs or crashes.
5. **Search is cancellable and generation-aware.** A new search invalidates stale work from the previous search.
6. **Text-layer absence is a capability distinction.** Scanned documents can be viewed; text selection/search capabilities depend on extracted text or OCR support.
7. **pdfrx behavior is platform/API sensitive.** Use `context7-mcp` or authoritative pdfrx documentation before changing viewer/controller/text-selection APIs.

## Debugging workflow

1. Identify the PDF type: normal text PDF, scanned PDF, mixed text/images, corrupted file, very large document.
2. Reproduce with the closest fixture in `test/fixtures/pdfs/` before adding new fixtures.
3. Localize the layer: pdfrx rendering, geometry conversion, overlay placement, OCR extraction, search state, or UI state.
4. For selection/highlight bugs, verify normalized rects independently of zoom and screen size.
5. For OCR issues, check cache key inputs, rendered image dimensions, Tesseract language config, and whether OCR is supported on the platform.
6. Convert confirmed behavior into tests using the smallest deterministic fixture.

## Verification

Use targeted tests first, then `/mood-verify`:

```sh
flutter test test/pdf_reader_test.dart
flutter test test/pdf_geometry_test.dart
flutter test test/pdf_ocr_service_test.dart
flutter analyze
```

If OCR or pdfrx behavior is platform-specific, state clearly whether verification was unit-level, emulator/device-level, or not performed.

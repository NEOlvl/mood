---
name: mood-reader-engine
description: Work on Mood's EPUB, FB2, and TXT reflowable reader engine, including foliate WebView integration, CFI locations, pagination, selection, highlights, and search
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

# Mood reader engine playbook

Use this skill for work on the EPUB/FB2/TXT reading engine, foliate-js WebView integration, CFI positions, pagination, selection, highlights, reader search, reading settings, or chapter/navigation behavior.

Pair it with `/mood-implementation` and, for user-facing UI changes, `/mood-design-review` and `/mood-accessibility-review`.

## Key architecture

- Interface: `lib/application/reader/reader_engine.dart`
- Main implementation: `lib/data/reader/inapp_webview_reader_engine.dart`
- JS bridge/assets: `assets/reader/reader_bridge.js`, `assets/reader/foliate/`
- Relevant tests: `test/reader_screen_test.dart`, `test/reader_cfi_fallback_test.dart`, `test/reader_search_controller_test.dart`, `test/reader_immersive_layout_test.dart`

The reader serves local HTML/JS/fonts/book bytes through a virtual origin (`moodreader` custom scheme on iOS, intercepted HTTPS origin on Android). Do not replace this with a localhost server or network dependency. Book bytes must not be passed through the asynchronous JS bridge as base64 strings.

## Invariants

1. **CFI is the source of truth.** Page numbers are display conveniences and may change with typography/viewport. Store CFI/range plus quote text where possible.
2. **Spine index and TOC id are different.** `chapterIndex` is a spine/section index; `tocItemId` is a pre-order TOC row id. Never use one as the other.
3. **Selection chapter labels must come from the selection range** when available, not merely from the currently visible page.
4. **The bridge is asynchronous and event-driven.** Cache desired state in Dart and replay it after `open`/bridge readiness instead of assuming JS calls land immediately.
5. **Reader resources stay local.** `blockNetworkLoads` is intentional; do not weaken it without an explicit product/security reason.
6. **Native selection chrome is intentionally suppressed.** The DOM selection and `selectionchange` reporting must remain intact while the Flutter selection pill owns the visible action UI.
7. **Search is cancellable.** A new search supersedes the old one; stale batches must not mutate UI state.

## Debugging workflow

1. Reproduce with the smallest book/fixture and identify whether the failure is in Dart state, bridge transport, JS/foliate behavior, or book content.
2. Inspect existing logs/bridge events before adding new logging. Add targeted temporary logs only around the suspected boundary.
3. Check whether the bug depends on reading mode, font size, theme, chapter boundary, restore-after-restart, or selection state.
4. For chapter-boundary/pagination bugs, test both forward and backward navigation; these bugs often differ by direction.
5. For selection/highlight bugs, verify exact CFI range, quoted text, host-coordinate rects, and behavior after changing font size.
6. Convert confirmed behavior into a regression test whenever practical.

## Verification

Use targeted tests first, then `/mood-verify`:

```sh
flutter test test/reader_screen_test.dart
flutter test test/reader_cfi_fallback_test.dart
flutter test test/reader_search_controller_test.dart
flutter test test/reader_immersive_layout_test.dart
flutter analyze
```

If the change affects imported book structure or content handling, also use `/mood-import-formats`. Do not claim real-device WebView verification unless it actually happened.

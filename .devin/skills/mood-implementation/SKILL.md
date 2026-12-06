---
name: mood-implementation
description: Implement Flutter/Dart changes in Mood with correct architecture, documentation lookup, localization, theming, and regression tests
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

# Mood implementation playbook

Use this skill for any Flutter/Dart implementation work in Mood.

## Before coding

1. Read the relevant parts of `TZ.md`, `AGENTS.md`, nearby code, and existing tests. Follow existing patterns before inventing new ones.
2. Identify the owning layer: `presentation`, `application`, `domain`, or `data`. Keep responsibilities in their own layer.
3. If the task depends on Flutter, Dart, Riverpod, go_router, Drift, `flutter_inappwebview`, `pdfrx`, file APIs, or platform behavior, use `context7-mcp` or another authoritative documentation source before coding. Do not guess APIs.
4. Preserve the offline-first and privacy requirements: no analytics, accounts, or network dependency unless the user explicitly asks.

## Project invariants

- Screens and widgets live in `lib/presentation`; state orchestration in `lib/application`; pure models and repository contracts in `lib/domain`; Drift, filesystem, parsers, and platform implementations in `lib/data`.
- Do not use raw colors in screens. Use `MoodThemeTokens`, `ReaderThemeTokens`, and `MoodLayoutTokens`.
- UI strings belong in `lib/l10n/app_ru.arb`; run `flutter gen-l10n` after editing them.
- Drift schema changes belong in `lib/data/database/tables.dart`; run `dart run build_runner build` after schema changes.
- Reading positions and bookmarks must survive font/layout changes: use CFI/range/rect data plus quoted text as appropriate, not only a display page number.
- Heavy import/parsing work must not block the UI isolate.
- User-facing errors must be specific, localized Russian messages: what happened and what the user can do next.

## Implementation loop

1. For a bug, first reproduce it or write a failing regression test when practical.
2. Make the smallest coherent change that satisfies the requirement.
3. Consider empty, loading, error, disabled, large-content, restore-after-restart, accessibility, and text-scaling states when they apply.
4. Add or update tests at the lowest level that proves the behavior: unit for logic, widget for UI behavior, integration only for cross-screen flows.
5. Use `/mood-verify` before reporting completion.

## Feedback integration

If the user corrects the implementation approach, complains about quality, or repeats a requirement, stop and use `/mood-feedback-loop`. Treat the correction as evidence that a rule, skill, test, or documentation artifact may need to evolve.

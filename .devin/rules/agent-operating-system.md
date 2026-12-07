---
description: Skill routing and self-improvement policy for Mood
trigger: always_on
---

# Mood agent operating system

## Skill routing

- For any Flutter/Dart implementation work, use `/mood-implementation`.
- For UI, visual, UX, theme, icon, copy, empty-state, or reader-control work, also use `/mood-design-review` and `/mood-accessibility-review`.
- Before reporting completion of a non-trivial change, use `/mood-verify`.
- When the user corrects, criticizes, rejects, or repeats a requirement, immediately use `/mood-feedback-loop`.
- After significant milestones, before release-quality passes, or when the feedback log accumulates related entries, use `/mood-evolution-review` to consolidate the instruction system.
- For library, framework, platform, or package API uncertainty, use `context7-mcp` before coding; do not guess APIs.
- Use `frontend-design` and `accessibility` as source checklists, but apply them through the Mood-specific skills above. Use `web-design-guidelines` only for actual web artifacts such as `docs/prototype/mood.html`.
- If slash invocation is unavailable because the workspace was opened from the parent directory, read the corresponding `.devin/skills/<name>/SKILL.md` file and follow it directly.

## Domain routing

- EPUB/FB2/TXT reader engine, CFI, foliate/WebView, selection, highlights, reader search: use `/mood-reader-engine`.
- PDF rendering, pdfrx, text layer, OCR, normalized rects, PDF search/highlights: use `/mood-pdf-engine`.
- Book import, metadata, covers, duplicates, malformed/DRM files, format conversion, large-file import: use `/mood-import-formats`.
- Drift schema, migrations, repositories, backup data shape, user-data integrity: use `/mood-db-migrations`.
- Goldens, screenshots, visual diffs, prototype comparison, rebaseline decisions: use `/mood-visual-regression`.
- Startup/book-open/frame/import performance, large files, isolate/memory/render cost: use `/mood-performance-budget`.
- Release candidates, signing, CI release jobs, privacy/store/legal readiness: use `/mood-release-readiness`.

## Installed Flutter/Dart specialist skills

Use the official project-level skills in `.agents/skills/` as specialist references when they match the task:

- Unit-test creation: `/dart-add-unit-test`.
- Static analysis and mechanical Dart fixes: `/dart-run-static-analysis`.
- Widget tests: `/flutter-add-widget-test`.
- Integration tests: `/flutter-add-integration-test`.
- Responsive/adaptive layout: `/flutter-build-responsive-layout`.
- Overflow/unbounded-constraints layout failures: `/flutter-fix-layout-issues`.
- Manual JSON serialization for backup/simple data structures: `/flutter-implement-json-serialization`.

These specialist skills are subordinate to `TZ.md`, `AGENTS.md`, and Mood project skills. If they conflict with Mood architecture or product requirements, follow the Mood sources and record the conflict through `/mood-feedback-loop`.

## Excluded skills

Never invoke `pyqt6-ui-development-rules` or `hi-i-m-devin` for Mood unless the user explicitly asks about those skills. They are irrelevant to this Flutter project.

## Self-evolving rule system

Every corrective or evaluative user remark is input to the development system. Convert it into the smallest durable improvement: a regression test, a skill edit, a scoped rule, an `AGENTS.md` invariant, or product documentation. Log the action in `docs/agent-improvement/feedback-log.md`.

Do not turn every one-off comment into an always-on rule. If a remark should not become permanent guidance, record why and what weaker artifact was updated instead. The system must evolve without becoming contradictory or bloated.

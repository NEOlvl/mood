# Mood agent feedback log

This log is the memory of the project's self-improving development system. It records user corrections and quality remarks, then tracks what durable artifact changed because of them: tests, skills, rules, documentation, or verification steps.

Every entry must lead to one of three outcomes:

1. a durable improvement was applied;
2. the item is open and needs a decision;
3. the item was intentionally not promoted to permanent guidance, with a reason.

## Open improvements

_None yet._

## Promoted or applied improvements

- 2026-12-06 — Initial self-improvement system created at the user's request. Canonical playbooks live in `.devin/skills/`; routing and exclusion rules live in `.devin/rules/agent-operating-system.md` and `AGENTS.md`. `/mood-feedback-loop` captures lessons as they happen; `/mood-evolution-review` consolidates them over time.
- 2026-12-06 — Domain playbooks added for reader/PDF/import/database/visual/performance/release work, and official Flutter/Dart specialist skills were installed project-locally in `.agents/skills/` with `skills-lock.json`. External skills are routing references, while Mood-specific adaptations remain in `.devin/` so upstream copies can be compared or updated.

## Entries

Add newest entries at the top using the format from `.devin/skills/mood-feedback-loop/SKILL.md`.

### 2026-12-06 — external skill copies must remain lock-verifiable

- Trigger: internal validation during installation; whitespace normalization made five `.agents/skills` copies differ from `skills-lock.json`
- Context: project-level installation of official Flutter/Dart skills
- Type: verification gap / dependency integrity
- Root cause hypothesis: upstream skill files contain formatting details that are part of the lock verification input, so even harmless whitespace edits make installed copies diverge
- Durable fix: restored exact upstream copies, added the rule that Mood-specific adaptations belong in `.devin/` rather than upstream copies, and added `npx skills install --dry-run` to `/mood-verify`
- Recurrence guard: after installing or updating external skills, verify lock integrity before reporting completion
- Status: applied

### 2026-12-06 — accessibility skill was not discoverable

- Trigger: internal validation during bootstrap; `mood-accessibility-review` did not appear in skill search results
- Context: initial creation of `.devin/skills/`
- Type: skill gap / verification gap
- Root cause hypothesis: the YAML description contained an unquoted colon followed by a space, so the frontmatter was not parsed as intended
- Durable fix: rewrote the description without the problematic colon and added agent-instruction validation to `/mood-verify`
- Recurrence guard: validate YAML frontmatter, JSON config, skill discovery, and `git diff --check` after changing `.devin` instructions
- Status: applied

### 2026-12-07 — line-height setting did nothing because of a stray CSS brace

- Trigger: user report; "Плотно/Обычно/Свободно" in the reader had no visible effect
- Context: reader typography settings in `assets/reader/reader_bridge.js` `buildCSS`
- Type: product bug / verification gap
- Root cause hypothesis: a stray closing brace after the `body` block glued into the `p, li, ...` selector, making it invalid, so the CSS parser dropped the entire rule carrying `line-height`
- Durable fix: removed the stray brace; added `test/reader_css_test.dart`, which scans the buildCSS template and requires balanced braces plus the line-height rule; negative control confirmed the test fails with the stray brace present
- Recurrence guard: reader CSS/JS template edits must be followed by `flutter test test/reader_css_test.dart` and an emulator check of the affected setting
- Status: applied

### 2026-12-07 — iOS CI job descoped to manual runs

- Trigger: repeated CI failures on the iOS debug build
- Context: tesseract_ocr 0.6.0 lacks the ios/tesseract_ocr/Package.swift layout Flutter requires for SPM, and the CocoaPods fallback depends on an unpublished custom podspec
- Type: CI reliability / dependency integrity
- Root cause hypothesis: upstream packaging bug; README claims SPM support but the layout was never shipped
- Durable fix: iOS job now runs on workflow_dispatch/tags only, with the blocker documented in the workflow; documented fix path (plugin fork with SPM layout) for when iOS becomes a real target
- Recurrence guard: re-enable per-push iOS builds only after the plugin SPM layout is fixed and verified green
- Status: applied

### 2026-12-07 — scroll regression automation deferred deliberately

- Trigger: backlog item "regression coverage for continuous-scroll thrashing"
- Context: the bug was a dynamic interaction (async section loading vs trim races), not a pure-function error
- Type: verification gap / cost-benefit decision
- Root cause hypothesis: meaningful coverage requires browser-level or emulator-in-CI infrastructure the project does not have yet; extracting pure helpers would cover only index arithmetic and requires risky refactoring of the just-fixed pager
- Durable fix: documented manual QA script `docs/qa/reader-scroll-regression.md` covering thrashing, style-change position stability, and selection/bookmarks in scroll mode
- Recurrence guard: run the script after every paginator/bridge change; revisit automation when emulator-in-CI lands
- Status: applied (manual coverage), automation deferred


### 2026-12-07 — golden tests use the test fallback font deliberately

- Trigger: first golden test rendered text as tofu despite FontLoader wiring
- Context: variable TTFs (Inter-Variable) do not resolve reliably in widget tests; plain text rendered while component text did not, and even explicit DefaultTextStyle did not fix it consistently
- Type: verification infrastructure decision
- Root cause hypothesis: variable-font instantiation inside the test engine is unreliable; the fallback font is the deterministic path
- Durable fix: goldens accept fallback-font text, load only the lucide icon font, decision recorded in the visual-regression skill
- Recurrence guard: do not add ad-hoc font loading per test; follow the skill
- Status: applied


### 2026-12-07 — cross-platform goldens need a tolerance comparator

- Trigger: the first golden test passed locally on Windows but failed on Linux CI with a 0.67% pixel diff
- Context: even the flutter_test fallback font rasterizes differently across host platforms (FreeType antialiasing); byte-identical goldens across OSes are not achievable
- Type: verification infrastructure defect
- Root cause: assumption that fallback-font text is byte-stable cross-platform — wrong, subpixel antialiasing differs per host
- Durable fix: test/flutter_test_config.dart installs a tolerance comparator (2%) that absorbs rasterization noise while catching real layout/color regressions
- Recurrence guard: any new golden workflow must assume tolerance-based comparison, never byte equality
- Status: applied

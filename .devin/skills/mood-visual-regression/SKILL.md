---
name: mood-visual-regression
description: Build and maintain Mood visual regression coverage with deterministic widget tests, golden files, screenshots, prototype comparison, and controlled rebaseline discipline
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

# Mood visual regression playbook

Use this skill for golden tests, screenshot verification, prototype visual comparison, visual regressions, rebaselining, or design-system snapshot coverage.

Pair it with `/mood-design-review`; visual similarity is not enough if hierarchy, copy, or interaction states are wrong.

## Current reality

The TZ asks for golden tests, but the project does not yet have broad `matchesGoldenFile` coverage. Do not pretend golden coverage exists. When adding it, start with deterministic high-value components and states.

Useful references:

- Prototype/spec: `docs/prototype/mood.html`, `docs/design/MOOD_HTML_SPEC.md`, `docs/design/theme-spec.md`
- Theme tokens: `lib/presentation/theme/mood_theme_tokens.dart`, `lib/presentation/theme/reader_theme_tokens.dart`
- Existing widget tests in `test/`

## Font decision (settled 2026-12)

Text in goldens renders with the flutter_test fallback font (tofu boxes), not
the bundled Inter/Lora. Experiments showed the variable TTFs do not resolve
reliably inside widget tests, while fallback glyphs are byte-stable across
Windows and Linux. Goldens therefore verify layout, color and structure — not
typeface shapes. Icon fonts (lucide) are loaded explicitly in the test harness
because icons otherwise render as tofu too. Revisit real-font goldens only
with a proven harness, never ad hoc per test.

## Golden-test principles

1. Goldens must be deterministic: fixed surface size, fixed test fonts or bundled fonts, fixed clock/data, no network images, no random ordering.
2. Cover states, not only happy paths: empty, loading, error, selected, disabled, progress, long Russian text, text scaling.
3. Start with reusable design-system components before full-screen goldens.
4. Reader themes require separate coverage: light, sepia, dark.
5. Use the prototype as a design reference, not a demand for pixel-perfect identity across different rendering engines.
6. Never update goldens automatically just because they fail. `--update-goldens` is a deliberate rebaseline after an intentional visual change.

## Workflow for new visual coverage

1. Choose a small high-value surface: component, sheet, empty state, reader controls, or navigation shell.
2. Build a deterministic test harness using existing test helpers where possible.
3. Add a `matchesGoldenFile` assertion only after the widget behavior test already passes.
4. Generate initial goldens intentionally and inspect them visually.
5. Commit both test and golden files together when the team uses version control.

## Rebaseline discipline

When a golden fails:

1. Inspect the actual diff/image first.
2. Classify it as intentional improvement, accidental regression, or environment noise.
3. If accidental, fix the widget rather than rebaselining.
4. If intentional, rebaseline only the affected goldens and state why.
5. Record recurring brittle patterns in `/mood-feedback-loop` so the harness improves.

## Verification

```sh
flutter test test/<targeted_visual_test>.dart
flutter analyze
```

If screenshots are taken on a real device/emulator, identify them as device evidence separately from golden tests.

---
name: mood-design-review
description: Review and implement Mood UI with its Organic Editorial visual identity, design tokens, typography, states, and restrained mobile UX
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

# Mood design review

Use this skill whenever creating or changing UI, themes, icons, reader controls, empty states, visual copy, or interaction details.

Mood already has an established visual identity: warm paper minimalism / Organic Editorial UI. Do not reinvent it or import generic SaaS/card/template patterns. The brief and prototype win over personal taste.

## Required references

Before changing design-sensitive code, inspect the relevant sources:

- `TZ.md`, especially sections 4 and 7
- `docs/design/MOOD_HTML_SPEC.md` and `docs/design/theme-spec.md` when available
- `lib/presentation/theme/mood_theme_tokens.dart`
- `lib/presentation/theme/reader_theme_tokens.dart`
- Existing reusable components in `lib/presentation/components/`

## Design checklist

1. **Purpose first.** Identify the user's job on this screen or control. Remove anything that does not help that job.
2. **Book-first hierarchy.** The book, reading progress, quote, or current action must dominate; chrome stays quiet.
3. **Tokens only.** No raw colors, ad-hoc radii, or one-off shadows in screens. Use theme and layout tokens.
4. **Typography roles.** Lora for display/titles, Inter for UI, Literata for reading text unless the design system changes. Preserve hierarchy, line height, and Cyrillic quality.
5. **Restraint.** Spend emphasis in one place per screen. Prefer quiet surfaces and precise spacing over decorative effects.
6. **Real states.** Design empty, loading, error, disabled, selected, progress, and restored states when applicable.
7. **Russian copy.** Use sentence case, plain verbs, and consistent action names. Errors say what happened and what to do next; empty states invite action.
8. **Motion.** Animation should explain a user action or state change. Respect reduced-motion settings.
9. **Mobile fit.** Portrait phones are primary; landscape and tablets must not break. Respect safe areas and text scaling.

## Working process

1. Before implementation, internally formulate a short design intent: the user job, the dominant element, and the quiet supporting elements.
2. Reuse existing components first. Extend a component only when the new state is a real pattern, not a one-off.
3. After implementation, critique the result as a design lead: hierarchy, spacing, typography, token usage, copy, states, and whether anything feels templated.
4. If screenshots, widget tests, or golden tests are available, use them as evidence. If not, state that visual verification was not performed.
5. Remove one unnecessary decoration or complexity before finishing when possible.

## Accessibility overlap

Visual quality is incomplete if the UI is inaccessible. Pair this skill with `/mood-accessibility-review` for interactive or user-facing UI work.

---
name: mood-accessibility-review
description: Audit and implement Mood mobile accessibility, including semantics, contrast, touch targets, text scaling, reduced motion, TalkBack, and VoiceOver readiness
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

# Mood accessibility review

Use this skill whenever UI or interaction changes, and whenever the user asks about accessibility, screen readers, contrast, scaling, keyboard/focus, or reduced motion.

The global `accessibility` skill is a WCAG source checklist. Adapt its principles to native Flutter/mobile behavior instead of copying web-only patterns.

## Flutter/mobile checklist

### Semantics and assistive technology

- Icon-only buttons need meaningful Russian semantics labels or tooltips; decorative icons/images must not create noise.
- Use `Semantics`, `MergeSemantics`, `ExcludeSemantics`, or widget `tooltip`/`semanticsLabel` where appropriate.
- Headings, selected states, progress, expanded/collapsed states, and errors must be exposed semantically, not only visually.
- Check semantic traversal order: it should match the visual and task order.
- Bottom sheets and dialogs must make their purpose and dismissal path clear to TalkBack/VoiceOver users.

### Operability

- Interactive targets must be at least 44 logical pixels in each dimension.
- Gestures such as swipes and edge taps need accessible alternatives when they are the only way to perform an action.
- Do not trap focus or semantics inside sheets/dialogs unless that containment is intentional; always provide a clear escape.
- If desktop/web keyboard input is supported, visible focus and keyboard activation must work.

### Perception and readability

- Text contrast: WCAG AA target is 4.5:1 for normal text and 3:1 for large text; essential UI components and focus/state indicators target 3:1.
- Do not communicate state by color alone; pair color with icon, text, shape, or semantics.
- Test text scaling. Existing project tests include `test/text_scaling_test.dart`; extend coverage when adding text-dense UI.
- Respect safe areas, system font scaling, and small-screen widths.

### Motion and cognition

- Respect reduced-motion settings through `MediaQuery.disableAnimationsOf(context)` where relevant; use `MediaQuery.accessibleNavigationOf(context)` to adapt navigation when assistive technology is active.
- Do not make animation the only carrier of important information.
- Keep interaction models consistent: the same action keeps the same name, position, and result across the flow.

## Reader-specific risks

- Text selection, highlight creation/editing, search-result navigation, and PDF/EPUB controls must be understandable without relying on visual selection alone.
- Progress and page/location information should be available semantically without overwhelming the reading experience.
- Theme changes must preserve contrast in light, sepia, and dark reader modes.

## Verification

- Add or update widget/semantics/text-scaling tests when practical.
- Run targeted tests plus `flutter analyze`; use `/mood-verify` for the full verification decision.
- If a device is available, manually check TalkBack/VoiceOver for critical flows. Do not claim manual screen-reader verification unless it was actually performed.

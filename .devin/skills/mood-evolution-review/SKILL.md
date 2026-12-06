---
name: mood-evolution-review
description: Periodically consolidate Mood feedback, remove stale guidance, promote repeated lessons, and keep the project instruction system effective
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

# Mood evolution review

Use this skill after a significant milestone, before a release-quality pass, when `docs/agent-improvement/feedback-log.md` has several related entries, or when the user asks whether the development system itself is improving.

This is the consolidation counterpart to `/mood-feedback-loop`: the feedback loop captures and applies local lessons; this review keeps the whole instruction system coherent over time.

## Inputs

Review these artifacts together:

- `docs/agent-improvement/feedback-log.md`
- `AGENTS.md`
- `.devin/rules/agent-operating-system.md`
- `.devin/skills/*/SKILL.md`
- `.devin/config.json`
- `.agents/skills/*/SKILL.md` inventory and `skills-lock.json` when present
- recent test failures, recurring review comments, and relevant recent diffs

## Review questions

1. Which feedback entries repeat the same root cause?
2. Which rule or skill edit actually prevents recurrence, and which is only narrative?
3. Is any guidance obsolete, contradictory, duplicated, too broad, or too specific to one incident?
4. Is `AGENTS.md` still short and stable? Detailed procedures should live in skills.
5. Are verification gaps represented in `/mood-verify` or in executable tests rather than only in prose?
6. Are excluded or preferred skills still correct for the current project phase?
7. Are any important lessons still trapped in conversation history instead of durable project artifacts?

## Consolidation actions

Apply the smallest coherent set of actions:

- Promote repeated lessons into the relevant skill or scoped rule.
- Move durable project-wide invariants into `AGENTS.md` only when they are concise and stable.
- Rewrite or remove guidance that is obsolete, contradictory, or evidence-free.
- Add missing verification rows to `/mood-verify` or convert them into executable tests/checks.
- Update the feedback log: mark items as promoted, superseded, rejected with reason, or still open.
- If a lesson needs design or accessibility enforcement, update `/mood-design-review` or `/mood-accessibility-review` rather than creating a parallel rule.
- Do not fork upstream Flutter/Dart skills by editing `.agents/skills` for Mood-specific lessons. Capture project adaptations in `.devin/skills` or `.devin/rules` so external skill copies remain easy to compare or update.

## Output

Finish with a compact report:

1. patterns found;
2. artifacts changed;
3. entries promoted or intentionally left local;
4. open questions for the user, if any.

Do not grow the instruction system just to make it look active. A good evolution review may delete or simplify guidance.

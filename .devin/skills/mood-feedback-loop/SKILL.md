---
name: mood-feedback-loop
description: Convert every user correction or quality remark into a durable improvement of Mood's code, tests, rules, skills, or documentation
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

# Mood feedback loop

Use this skill immediately when the user corrects, criticizes, rejects, or repeats a requirement. Examples include "не так", "плохо", "ты опять", "почему", "я же просил", a rejected approach, a repeated quality complaint, or a correction caused by missing verification.

Also use it when a project rule, skill, or configuration fails validation or is discovered not to activate as intended. System defects are feedback too.

The goal is not just to fix the current task. The goal is to improve the development system so the same class of mistake becomes less likely.

## Principles

- Treat feedback as evidence, not as an inconvenience.
- Preserve the user's exact words or a close quote; do not soften them away.
- Do not blindly turn every remark into an always-on rule. Choose the smallest durable artifact that prevents recurrence.
- Never use the feedback log as a substitute for improving instructions, tests, or code.
- If no permanent rule is justified, record the reason and what weaker artifact was updated instead.

## Procedure

1. **Capture.** Add an entry to `docs/agent-improvement/feedback-log.md` with date, exact trigger, context, classification, root-cause hypothesis, durable fix, and recurrence guard.
2. **Classify.** Choose one or more types:
   - product fact or requirement
   - architecture/code-pattern gap
   - design-system gap
   - accessibility gap
   - verification/test gap
   - communication/expectation gap
   - missing or unclear rule
   - missing or weak skill
3. **Choose the durable fix.**
   - One-off behavioral bug → regression test.
   - Repeated procedural mistake → edit the relevant `.devin/skills/<name>/SKILL.md`.
   - Always-true invariant → edit `AGENTS.md` or `.devin/rules/agent-operating-system.md` sparingly.
   - Scoped-file concern → create or edit a focused rule in `.devin/rules/`.
   - Product fact → update `TZ.md` or the relevant design/QA documentation.
   - External API uncertainty → strengthen the documentation lookup step in `/mood-implementation` or the relevant skill.
4. **Apply the improvement in the same turn** unless the user explicitly asks you not to or the change would be destructive.
5. **Add a recurrence guard** when possible: a test, lint-like check, checklist item, or verification matrix update.
6. **Report back** with both parts: what was fixed in the product and what changed in the development system.

## Consolidation

When the log accumulates several related entries, when a milestone finishes, or when the user asks for a review, use `/mood-evolution-review` instead of doing an ad-hoc consolidation here.

## Log entry format

Use this format in `docs/agent-improvement/feedback-log.md`:

```markdown
### YYYY-MM-DD — short title

- Trigger: "exact or close user words"
- Context: task/files/behavior involved
- Type: verification gap / design gap / ...
- Root cause hypothesis: ...
- Durable fix: what rule, skill, test, or doc changed
- Recurrence guard: how we detect/prevent this next time
- Status: applied / open / rejected with reason
```

# Plan 68: Fast runs keep tests apart, run in parallel, and report what they did

**Created**: 2026-12-11
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

`--fast` runs tasks in parallel only where their tests keep data apart, holds tasks apart on shared code but never on shared docs, names the file that serialized a run.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

A client project's fast runs broke each other's test database (plan 3), ran one or two tasks at a time behind shared READMEs (plan 4: 7 tasks in 2¼ hours). Runs after plan 67, which edits the same landing code.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #897 — Fast mode checks the tests keep their data apart before it runs them in parallel
- #898 — Fast mode holds tasks apart on shared code only, and names the file that serialized a run

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start moves these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

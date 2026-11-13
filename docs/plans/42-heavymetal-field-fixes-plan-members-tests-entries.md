# Plan 42: heavymetal field fixes: plan members, Tests entries, deferred human tests

**Created**: 2026-11-12
**Status:** READY
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A project running SprintBias for months hit four rough edges: plan notes counted
as members, prose Tests fields buried real warnings, a plan's human test could
not wait for a live product, and reworded checks piled up in long-lived tests.
Each fix lands upstream so that project can upgrade and drop its local patches.


## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->



## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #557 — Plan members are read only from the plan's Member tasks section
- #558 — Tests field takes whole entries, a bash prefix, and project test roots
- #559 — A plan's human test can be deferred, refreshed in place, and closed on its own
- #560 — Human-test refresh replaces a reworded check instead of adding a duplicate
- #561 — Person tasks keep go-live steps out of the plan's human test

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

# Plan 69: Profile and audit hand over ready work

**Created**: 2026-12-11
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Profile and the policy audit hand the person finished judgments: the pointer check reads another repo's paths as theirs, `profile check` names a stack layer with no line and a standard update that reaches a pointed layer, and the audit proposes a verdict for each gap so the person reviews instead of deciding from scratch.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

Found in a client project's first profile and audit: 29 false dead pointers, three standard layers with no line at all, and nine decision tasks covering 82 rules with no suggested answer.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #900 — The pointer check honors a guide's note that its paths belong to another repo
- #901 — Profile check names a stack layer with no line, and a standard update reaches a pointer layer
- #903 — The policy audit proposes a verdict for each gap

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

# Plan 58: Lean and self-healing: ids, validate and GitHub sync

**Created**: 2026-12-07
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Every task ID means one thing to every tool, `validate` spends its time only where it guards something, and GitHub sync keeps working through a missing token, an unusual default branch, a project's own workflow file, or a bad push to the SprintBias repo. A person who types `012` or `12` gets the same task from every command, runs `validate` on a large project in a few seconds, and sees each sync run either do its job or say in one plain line why it did not.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

The 2026-12-07 efficiency, elegance and antifragility review measured validate at 16.3s where 4.7s does the same job, found id parsing written four ways that disagree on `012`, and found three places where a failure reads as success or one push breaks every install. Each fix removes code or a second source of truth rather than adding a system.

## Decided

- Decided: the plan starts after plan 57's #817 and #818 land, because #821 and #823 reshape the duplicate repair and the sync duplicate warning those two tasks wrote.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #820 — validate checks done/ tasks only for duplicate IDs
- #821 — 012 and 12 are one task ID everywhere
- #822 — One shared helper reads task-id arguments
- #823 — One id-list parser serves validate and the duplicate repair
- #824 — GitHub sync is on exactly when its workflow is installed
- #825 — Sync follows the default branch and installs pin a release
- #826 — The label workflow degrades as gently as the task sync
- #827 — Human test for plan 58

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

## Polish

Polished 2026-12-08, one fixing run per area.

- lane 1: 5 fixed · 0 filed
- suite: green

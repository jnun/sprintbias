# Plan 56: GitHub sync you can trust

**Created**: 2026-12-07
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

GitHub sync does what it says on every repo, every time: a task file's state reaches its issue, labels and Project board card; an API hiccup or a busy repo never duplicates an issue or drops a change; setup never overwrites or deletes a project's own GitHub files; and `./sprint.sh sync` either completes or changes nothing. `test-github-sync.sh` grows to run every workflow step against a fake `gh`, so the next audit has nothing left to find by reading alone.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

GitHub sync has broken many times, and each audit has found more. The three audits of 2026-12-07 reproduced duplicate-issue floods, silent aborts and overwritten user files by running the steps; the test suite passed through all of them because it only syntax-checked most steps.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #807 — GitHub task sync never duplicates an issue or silently drops a task
- #815 — GitHub task sync brings every task's issue to its file's state on each run
- #811 — GitHub task sync keeps every board card in its task's column
- #812 — GitHub label sync updates the board for every status label
- #813 — Setup leaves a project's own GitHub files in place
- #814 — sync completes or changes nothing
- #816 — Human test for plan 56

## Decided

- Decided: #811 splits into #815 (every run converges each issue on its file, replacing the changed-files path) and #811 (the board cards follow), because one converge loop deletes the diff failures instead of guarding them and the whole change does not fit one worker session.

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

Polished 2026-12-07, one fixing run per area.

- lane 1: 3 fixed · 0 filed
- lane 2: 1 fixed · 0 filed
- docs: 5 fixed · 0 filed
- suite: green

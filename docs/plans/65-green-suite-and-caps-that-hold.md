# Plan 65: Green suite, and caps that hold

**Created**: 2026-12-11
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

The suite is green on everything plans 62–64 built, and the size caps hold with room to spare because whole sections move out of lib.sh, the manual and help instead of being trimmed a line at a time. A failed polish fix undoes only its own change.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

The run's single end-of-run suite came back red (6 of 75 scripts); #860 trims tests and needs a green baseline, so this plan runs before it.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #873 — The suite is green again after plans 62–64
- #874 — lib.sh, the manual and help fit their caps by moving code out, not trimming
- #875 — A reverted polish fix undoes only its own change
- #866 — The chat conversation's baseline offer creates the policy audit task filled in, as profile's does
- #870 — Bring project docs in step with finished work
- #876 — Human test for plan 65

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

Polished 2026-12-11, one fixing run per area.

- docs: 3 fixed · 0 filed
- docs: 1 fixed · 0 filed
- suite: green

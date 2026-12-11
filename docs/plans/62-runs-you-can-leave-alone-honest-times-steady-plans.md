# Plan 62: Runs you can leave alone: honest times, steady plans, no hangs

**Created**: 2026-12-10
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A person can start a long run, walk away, and trust what they come back to: the Mac stayed awake, no test hung the run, each task's time is its own, the plan holds the tasks they planned plus the ones the run named as it added them, doc follow-ups come in small per-document tasks, and polish says plainly whether a full suite ran. The suite's own caps (lib.sh lines, manual words) are back under their limits.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

Field reports from a long run on another project, plus the caps this repo's last run went over.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #844 — The work log shows each task's own time
- #845 — A plan grows only by tasks its own run files, each one named
- #846 — A run keeps the Mac awake until it ends
- #847 — Each test script has a timeout of its own
- #848 — Doc follow-ups stay small: one task per document
- #849 — Polish with no TEST_SUITE finds the suite or says it ran none
- #841 — Bring project docs in step with finished work
- #842 — lib.sh is 6030 lines, over its 6000-line cap in test-policy.sh
- #843 — DOCUMENTATION.md is 2558 words, over the 2,500-word cap in test-manual-lean.sh
- #865 — Human test for plan 62
- #857 — Filing tasks never makes two tasks wait on each other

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
- unlisted: 0 fixed · 0 filed
- docs/sprintbias/scripts: 2 fixed · 0 filed
- suite: green

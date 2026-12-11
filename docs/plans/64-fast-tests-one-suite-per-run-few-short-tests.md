# Plan 64: Fast tests: one suite per run, few short tests

**Created**: 2026-12-10
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Testing stops stretching the timeline: a run checks the full suite once, at its end; agents prove each outcome with the fewest, fastest checks and add a test only to lock in a defect they fixed; and every suite script finishes in under a minute, so a full run takes minutes, not most of an hour.

## Decided

- Decided: speed comes from fewer suite runs, removed waits and removed duplicate cases, never from a removed guard; one green full suite on the current files gates every plan close and every release.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

The project policy is to streamline testing; measured runs show the suite and polish passes dominating run time. It runs before plans 62 and 63 so they build on the faster loop.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #858 — Polish runs the full suite once per run, at the end
- #859 — Tests stay few and fast: the policy and polish's prompt say so
- #860 — Every suite script finishes in under a minute
- #878 — The slow suite scripts finish in under a minute and the suite in under four
- #863 — Human test for plan 64
- #861 — A release ships only from a green full suite and a working fresh install
- #862 — Headless workers run long commands without wake-ups or sleeps
- #879 — A stubbed work run costs a fraction of a CPU second
- #881 — The remaining slow suite scripts finish in under a minute and the suite in under four (follow-on of #878)
- #882 — The suite's CPU drops a third so every script stays under a minute and the suite under four
- #883 — The suite reaches every script under a minute and the whole run under four minutes on a quiet machine (follow-on of #882)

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

- lane 1: 1 fixed · 0 filed
- lane 2: 2 fixed · 0 filed
- suite: green

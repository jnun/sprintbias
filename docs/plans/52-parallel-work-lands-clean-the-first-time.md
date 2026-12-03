# Plan 52: A plan runs start to finish with no person in the loop and lands clean

**Created**: 2026-12-02
**Crew**: none

## Goal

A person starts a plan and walks away. The plan runs start to finish with no person in the loop. Every AI pass finishes what it starts. Landing checks each task against its declared files. The person comes back to finished work and one human test. One honest line per run shows whether rework is falling.

## Why

Most rework here has four causes. The shell misreads AI-written text; plan 46 fixes that. Tasks miss edge cases. Passes stop at their turn limit. Workers change files they did not declare. This plan fixes the last two and sharpens the brief. It also clears the person out of the run: their checks wait in one task at the end. It leaves one way to run a plan: `work`. It adds nothing new for an agent to learn.

## Member tasks

- #737 — AI passes finish their job instead of stopping at the turn limit
- #738 — The run's Cost line is honest and counts rework
- #774 — A landed task's changed files are checked against the files it declared
- #775 — Tasks state the problem and point at guides, never at line numbers
- #756 — Plan start moves every person check into the plan's one human test and names the person's steps up front
- #759 — Crew narrows to members with different powers

## Signoff (human)

- [ ] Run the next plan with `./sprint.sh work plan:<id>` and read its Cost line: fewer fix tasks per task than plans 45 and 48.

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

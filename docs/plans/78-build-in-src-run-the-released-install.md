# Plan 78: Build in src/, run the released install

**Created**: 2026-12-15
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

This repo runs SprintBias exactly as an installed project does: `docs/` and `docs/sprintbias/` are the installed copy, all editing happens in `src/`, and `./release.sh`, run when the work is done, is the one thing that changes what runs. The SprintBias running a build is never the one being changed, the tests exercise `src/`, and other projects get only released code.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

We have been building the plane while flying it: a run reloads `docs/sprintbias/` from disk while its workers edit it, so in plan 76 the run that built #968 proved other tasks with the `lib.sh` and `work.sh` #968 was editing. The person's decision, 2026-12-15. This plan runs before plan 77, so plan 77 builds in `src/`.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #990 — release.sh installs src/ into this repo the way setup.sh installs any project
- #991 — Tests exercise src/, the code being built, not the installed copy in docs/
- #992 — Agents edit src/: the repo map, the change steps and open tasks name src/ paths
- #993 — setup.sh into another project installs only released code

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. Once the plan lands and its tests
     pass, these and every member's Signoff (human) move into one human test.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

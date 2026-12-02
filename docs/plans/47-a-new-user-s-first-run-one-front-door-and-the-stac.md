# Plan 47: A new user's first run: one front door, and the stack lands in the guides

**Created**: 2026-11-28
**Status:** READY
**Crew**: none

## Goal

A new user's first run has one obvious next step, and the choices made in it
land where every later agent and developer looks. Setup hands an empty folder
to `start`, so the idea comes before the stack, and hands a project with code
to `profile` and then `start`. When a project has no code yet, the framework,
dependency and tooling choices go into `docs/guides/build.md`, and a short
`docs/project.md` points at it. Two tasks, small changes to text and prompts,
proven by the existing setup, start and profile tests.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #701 — Setup hands a new user one front door: start for an empty folder, profile then start for code
- #702 — A new project's stack choices land in docs/guides/build.md, with docs/project.md pointing at them
- #753 — Human test for plan 47

## Signoff (human)

- [ ] From a fresh empty folder, install, say what you want in the start
  interview, and finish it: setup never asks about the stack first, and
  `docs/guides/build.md` plus a short `docs/project.md` are there at the end.

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Polish

Polished 2026-12-02, one fixing run per area.

- lane 1: 3 fixed · 0 filed
- suite: green

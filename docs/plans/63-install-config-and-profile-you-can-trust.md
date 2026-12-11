# Plan 63: Install, config and profile you can trust

**Created**: 2026-12-10
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Updating, configuring and profiling a project does what it says: an update never breaks a live run, `--version` answers, exec mode runs every command headless from an agent, TEST_SUITE can be set and profile sets it, polish works with any suite, the pointer check ignores other repos' paths and globs, and profile leaves no standards layer unrecorded, with a ready audit task for the ones the team points at its own guides.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

A field report from a long project build on 0.0.16x–0.0.169: each item cost the team time or left a check quietly off.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #850 — An update never rewrites a script a live run is reading
- #851 — sprint.sh --version prints the installed version
- #852 — SPRINTBIAS_MODE=exec runs every AI command headless from an agent session
- #871 — Fix #852: SPRINTBIAS_AGENT_MARKERS comment cut to two lines under its 
- #853 — config set takes TEST_SUITE, and profile writes it once confirmed
- #854 — Polish reads any suite's exit code, and the summary format it parses is documented
- #855 — The pointer check honours paths in other repos and globs
- #856 — Profile records every stack layer and offers a ready audit task
- #867 — Human test for plan 63
- #872 — Fix: lib.sh is 6024 lines, over test-policy.sh's 6000 cap (it was

- Decided: lib.sh is back under test-policy.sh's 6000-line cap (5998) by moving sprintbias_next_dep_resolution, which has one caller, into chat-folder.sh as _next_dep_resolution, and by trimming the AGENT_MARKERS comment to a 3-line contract, because the cap asks to delete or move code out rather than raise it.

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

- lane 1: 3 fixed · 2 filed
- lane 2: 1 fixed · 0 filed
- docs: 2 fixed · 0 filed
- suite: red

# Plan 55: Guide-audit bug fixes: GitHub sync, provider runs, command ids

**Created**: 2026-12-07
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Every promise the guides make about these features holds in the code. A project that sets one variable and one secret gets GitHub issues and a Project board that follow its task files. A headless AI run reports an unfinished pass as unfinished and sends its opening message, and subagent fan-outs never re-spawn. `ship` and `work` take several task ids, and the field trial counts caught versus escaped defects from the task files.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

The docs/guides audit of 2026-12-07 found each of these as a place where the guide is right and the code is wrong; each one fails silently (a green sync with a still board, a cut-off pass read as finished, a dropped id), so a person trusts a result that is false.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #795 — GitHub task sync reads the retired state file and a mistyped trigger path
- #796 — GitHub task sync matches the current task layout (no blocked, Done when)
- #797 — Moving a task file updates the GitHub Project board
- #798 — Unfinished turn-limit passes report failure
- #799 — Claude one-shot fallback sends the opening message with -p
- #800 — Polish breaker subagents carry the no-nesting rule
- #804 — ship takes several task ids
- #801 — work takes several task ids
- #802 — Field-trial counts tell agent-caught defects from human-found ones
- #803 — One-run Grok switch prints no model warning
- #805 — Human test for plan 55

## Decided

- Decided: #801 splits into #804 (ship) and #801 (work), because together they span `ship.sh` and `work.sh`, more than one worker session.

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

- docs: 6 fixed · 0 filed
- lane 2: 4 fixed · 0 filed
- suite: green

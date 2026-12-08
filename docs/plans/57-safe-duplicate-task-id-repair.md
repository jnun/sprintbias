# Plan 57: Safe duplicate task ID repair

**Created**: 2026-12-07
**Crew**: none

## Goal

A project that carries historic duplicate task IDs gets them repaired with one safe, repeatable command, and GitHub sync stops hiding the damage. `./sprint.sh validate --fix` keeps each ID on its older task, moves every other copy to a fresh ID and rewrites the references only one task can mean; sync meets any duplicate it still finds with a plain warning that names the files and the fix, and leaves that ID's issue alone.

## Why

Projects that grew through older tools (contactcmd holds two such pairs) have tasks that never reach the board, and today `validate --fix` hands the repair back to the person.

## Decided

- Decided: the plan has two independent members, because the repair lives in `validate-tasks.sh` and the warning in the shared reusable workflow, and neither needs the other's code.
- Decided: backlog task #742 stays outside the plan, because #817 covers every outcome it names under the opposite keeper rule; it retires once #817 lands.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #817 — validate --fix resolves duplicate task IDs safely
- #818 — GitHub task sync warns on a duplicate task ID and leaves that ID's issue untouched
- #819 — Human test for plan 57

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

- docs: 2 fixed · 0 filed
- lane 2: 0 fixed · 0 filed
- suite: green

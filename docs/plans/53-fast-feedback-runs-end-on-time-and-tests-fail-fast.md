# Plan 53: Fast feedback: runs end on time and tests fail fast with the cause

**Created**: 2026-12-02
**Crew**: none

## Goal

Every run gives fast, clear feedback. A finished session frees its slot at once. Tests run only when they answer a question. A failing test names its cause on the first line. A person always knows which mode ran.

## Why

Plan 46's last two tasks took 90 minutes. About 8 minutes went to a finished session that stayed open, and 12 to a task waiting behind it. Most of #694's hour went to editing copied test stubs and rerunning related tests. The suite reran twice on a real failure. None of this is rework; it is slow feedback.

## Member tasks

- #776 — A worker's session ends the moment it reports its result
- #777 — Work says when it runs in emit mode and how to run the pipeline itself
- #778 — Every test that fakes the AI uses one shared stub
- #779 — The suite runs its scripts in parallel and reports each failure with its cause
- #780 — A failing suite reruns only its failed scripts
- #781 — Workers run their task's Tests and the full suite runs at plan close and release
- #782 — Each test case names the real failure or user scenario it guards
- #783 — Run warnings print once per run
- #784 — Human test for plan 53

## Signoff (human)

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Polish

Polished 2026-12-05, one fixing run per area.

- docs: 2 fixed · 0 filed
- docs/tests: 4 fixed · 0 filed
- suite: green

## Completed

### Decided
- Decided: fixed polish-lib.sh _sb_polish_text cuts a report line at its first pipe even inside a quoted command, so a fixed line loses its because clause and its Decided line is truncated (as happened to task 779); left for the lane that owns polish-lib.sh, because the report fields are always written as "| test:" and "| files:", while a bare pipe is ordinary command text

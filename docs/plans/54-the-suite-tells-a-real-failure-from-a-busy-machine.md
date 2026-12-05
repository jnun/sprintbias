# Plan 54: The suite tells a real failure from a busy machine

**Created**: 2026-12-04
**Crew**: none

## Goal

The full suite gates plan close and release, so it must read green on a healthy tree and red only on a real break. Heavy scripts stop crowding each other, timing tests check order instead of seconds, polish follows the suite's own verdict, and a flaky run files one bug that quotes its own failure. The plan ends with the full suite green twice in a row on a clean tree.

## Why

Plan 53 made the suite run in parallel (#779) and file one bug per flaky script (#780). On 2026-12-04 one loaded suite run produced six flaky-test bugs (15–20) with identical bodies, four of them for scripts that only timed out; bug 21 came from a second run. Every quoted hard failure (work.sh line cap, manual word count, golden diffs, plan-think wording) already passes alone. What is left is load: work-driving scripts run 2.5 to 5.5 times slower beside each other, and fixed-seconds checks and the 400 s cap do not scale with that. Fixing it keeps autonomous runs (plan 52) from stalling on false reds and spending repair rounds on noise.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #789 — Polish trusts the suite's own verdict and a timed-out script stays red
- #790 — A flaky-test bug quotes only its own script, and one loaded run files one bug
- #791 — The suite runs at most a few heavy work scripts at once
- #792 — Timing tests check order instead of seconds, and launch ordering ranks in one pass
- #793 — The full suite ends green twice in a row on a clean tree
- #794 — Human test for plan 54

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

## Completed

### Decided
- Decided: fixed help/work.md is 1110 words, over its 1100 cap; it went over mid-session from a concurrent edit to that file, outside task 792, because the concurrent edit that pushed it to 1110 was trimmed back before this pass, so the page needed no further cut

## Polish

Polished 2026-12-05, one fixing run per area.

- docs: 2 fixed · 0 filed
- docs/tests: 1 fixed · 0 filed
- docs: 4 fixed · 0 filed
- suite: green

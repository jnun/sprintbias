# Plan 72: Docs in step, the philosophy shipped, and a suite you can measure

**Created**: 2026-12-13
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Every doc and policy guide describes the close plan 71 built, the
SprintBias philosophy ships where agents already read it, and the full suite
reports what each script costs. Plan 71 retired polish and added the test task
and the fix pass, and the guides still describe polish. The suite is the slowest
step of every plan close, and its speed cannot be fixed until its cost is
measured on CPU time, not on a busy machine's clock.


## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

- Order: #928 first (docs sweep), then #929 (philosophy) and #931 (suite measures) side by side: #929 shares `build.md` and `test-policy.sh` with #928, and #931 shares the ## Timing section of `docs/guides/running-tests.md`.
- Decided: #937 (cut the slow scripts) stays out of this plan, because it needs #931's numbers from this plan's full-suite run to pick its targets; it becomes its own plan once they exist.


## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #928 — Every doc reads polish as retired, and the policy guides name the test task
- #929 — Ship the SprintBias philosophy: mantra and bias for done in the manual, the five steps reworded in build.md
- #931 — The full suite reports each script's CPU seconds and the machine's load
- #941 — Tests for plan 72: Docs in step, the philosophy shipped, and a suite you can measure
- #943 — Fix plan 72: bash -c 'grep -n "\ fails (fix for the full suite)
- #944 — Fix plan 72: bash docs/tests/test-person-only.sh is flaky (fix for the full suite)
- #945 — Fix plan 72: bash docs/tests/test-work-parallel.sh is flaky (fix for the full suite)

## Decided

- Decided: #931 depends on #928, because #931 changes what the budget in `running-tests.md` ## Timing measures and #928 rewrites that same paragraph; #928's **Dependents** now names #929 and #931.
- Decided: #928, #929 and #931 each carry a **Touching:** line, because work holds members that share a file apart only by those lines.
- Decided: #928 adds a fixture case both ways (a live polish line fails, a retired one passes), because a stale-reference check proven only on today's tree passes when its pattern is dropped.
- Decided: #929 proves the ship-grep through the existing `test-manual-lean.sh` and `test-policy.sh` checks in place of a hand grep, and proves rule 6's `Decided:` wording is said once, because a hand grep is not a test and the Note asked for the trim with no check.
- Decided: #931's Problem names measuring only (cutting stays #937), and it gains Done when lines for an unreadable CPU time or load and an old or missing `run-all-times`, because those are the ways its own change can fail mid-suite.
- Decided: each member's first Done when names the part of the Goal it delivers, because the plan proves its Goal through them.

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

## Fix pass

- Round 1 · 2026-12-13 · `bash -c 'grep -n "\` → #943 (bug)
- Round 2 · 2026-12-13 · `bash docs/tests/test-person-only.sh` → #944 (bug)
- Round 3 · 2026-12-13 · `bash docs/tests/test-work-parallel.sh` → #945 (bug)

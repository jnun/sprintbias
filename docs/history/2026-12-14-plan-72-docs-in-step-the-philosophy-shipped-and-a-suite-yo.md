# Plan 72: Docs in step, the philosophy shipped, and a suite you can measure

**Finished**: 2026-12-14 · **Members**: 7

## Goal

Every doc and policy guide describes the close plan 71 built, the
SprintBias philosophy ships where agents already read it, and the full suite
reports what each script costs. Plan 71 retired polish and added the test task
and the fix pass, and the guides still describe polish. The suite is the slowest
step of every plan close, and its speed cannot be fixed until its cost is
measured on CPU time, not on a busy machine's clock.

## Why

- Order: #928 first (docs sweep), then #929 (philosophy) and #931 (suite measures) side by side: #929 shares `build.md` and `test-policy.sh` with #928, and #931 shares the ## Timing section of `docs/guides/running-tests.md`.
- Decided: #937 (cut the slow scripts) stays out of this plan, because it needs #931's numbers from this plan's full-suite run to pick its targets; it becomes its own plan once they exist.

## Decided

- Decided: #931 depends on #928, because #931 changes what the budget in `running-tests.md` ## Timing measures and #928 rewrites that same paragraph; #928's **Dependents** now names #929 and #931.
- Decided: #928, #929 and #931 each carry a **Touching:** line, because work holds members that share a file apart only by those lines.
- Decided: #928 adds a fixture case both ways (a live polish line fails, a retired one passes), because a stale-reference check proven only on today's tree passes when its pattern is dropped.
- Decided: #929 proves the ship-grep through the existing `test-manual-lean.sh` and `test-policy.sh` checks in place of a hand grep, and proves rule 6's `Decided:` wording is said once, because a hand grep is not a test and the Note asked for the trim with no check.
- Decided: #931's Problem names measuring only (cutting stays #937), and it gains Done when lines for an unreadable CPU time or load and an old or missing `run-all-times`, because those are the ways its own change can fail mid-suite.
- Decided: each member's first Done when names the part of the Goal it delivers, because the plan proves its Goal through them.

## What changed

- #928 — Every doc reads polish as retired, and the policy guides name the test task: Every maintainer guide, crew file and policy guide now describes plan close as the test task, the fix pass and `./sprint.sh ship <id>`, and `test-no-stale-refs.sh` fails on any doc or script that names polish as a live command. (docs/tasks/done/928-bring-the-maintainer-guides-in-step-with-polish-s.md)
- #929 — Ship the SprintBias philosophy: mantra and bias for done in the manual, the five steps reworded in build.md: The manual now opens with the mantra, the three Bias for done points and a pointer to the five steps; build.md and CLAUDE.md carry the five steps in the approved wording; manual rule 6 points at Bias for done point 1; and the tests check all of it. (docs/tasks/done/929-ship-the-sprintbias-philosophy-mantra-and-bias-for.md)
- #931 — The full suite reports each script's CPU seconds and the machine's load: `run-all.sh` now records each script's CPU seconds beside its elapsed time (result lines, `docs/tmp/run-all-times` as `ELAPSED NAME CPU`), judges `RUN_ALL_BUDGET` in CPU seconds, and ends its totals line with total CPU and the load at start, with a busy-machine note and `unknown` where a measure can't be read. (docs/tasks/done/931-the-full-suite-finishes-in-under-5-minutes-by-runn.md)
- #944 — Fix plan 72: bash docs/tests/test-person-only.sh is flaky: The re-run of `plan start 8` in test-person-only.sh now goes through the stub CLI and a clean env like every other AI step in the test, so it never calls the real AI. (docs/tasks/done/944-fix-plan-72-bash-docs-tests-test-person-only-sh-is.md)
- #945 — Fix plan 72: bash docs/tests/test-work-parallel.sh is flaky: Section 16 of the parallel pool suite now holds task 763 until 762 starts (STUB_UNTIL) instead of a fixed 15 s pause, so a loaded machine no longer lets 763 end before the freed slot is reused. (docs/tasks/done/945-fix-plan-72-bash-docs-tests-test-work-parallel-sh.md)
- #948 — Human test for plan 72: Docs in step, the philosophy shipped, and a suite you can measure (docs/tasks/done/948-human-test-for-plan-72-docs-in-step-the-philosophy.md)
- #941 — Tests for plan 72: Docs in step, the philosophy shipped, and a suite you can measure: Every member's tests and the full suite passed on the plan as built. (docs/tasks/done/941-tests-for-plan-72-docs-in-step-the-philosophy-ship.md)

## Follow-ups

- #942 — The stale-refs check reads only files that exist, and fails on one that is gone (docs/tasks/backlog/942-test-no-stale-refs-sh-lines-315-317-grep-the-delet.md)

# Task 989: A plan's test task runs its member commands in parallel before the full suite

**Feature**: none
**Created**: 2026-12-15
**Plan**: 77
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-plan-close.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

A plan's test task (`sprintbias_plan_test_run` in `signoff-lib.sh`) runs each member's commands one at a time, then the full suite, which runs them again. In plan 75's last pass the member commands took about 4 minutes (23:09:52 to 23:13:40 on 2026-12-14) before a 370-second suite, and every fix round repeats both.

## Done when (automated)

- [ ] The test task runs its member commands in parallel, up to the run's job count, each with its own test slot (`sprintbias_slot_claim`), and prints their results in member order; the full suite still runs once, last, only when every member command passed. `bash docs/tests/test-work-plan-close.sh`
- [ ] A member command that fails in parallel runs again alone before it counts, as a failure reruns today, so contention between commands never files a fix task. `bash docs/tests/test-work-plan-close.sh`
- [ ] `--steady` runs them one at a time as today. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: keep the member commands before the suite, because they are the cheap check that skips a suite pass when a member is red; run them at once to make that check cheaper.
- Decided: each command claims its own slot, because commands that share test data collide without one, and the rerun alone separates a real failure from contention.
- Source: `docs/tmp/work-plan-75-exec.out`; breaker review of plan 77.

## References

src/docs/sprintbias/scripts/signoff-lib.sh (`sprintbias_plan_test_run`, `sprintbias_run_reruns`)
src/docs/sprintbias/lib.sh (`sprintbias_slot_claim`)

## Grounding

**Touching:** src/docs/sprintbias/scripts/signoff-lib.sh, docs/tests/test-work-plan-close.sh, CHANGELOG.md

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

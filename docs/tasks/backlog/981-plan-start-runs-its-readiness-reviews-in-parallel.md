# Task 981: Plan start runs its readiness reviews in parallel in exec mode, as emit mode already does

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
**Tests**: bash docs/tests/test-human-test.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`plan-start.sh` runs one readiness review per member. In emit mode on an orchestration-capable host it runs them in parallel (`sprintbias_gate_parallel`, whose comment says the reviews are independent); in exec mode, the way `work plan N` runs, it reviews them one at a time (`sprintbias_gate_review` in a loop). Plan 76's ten reviews took 8 minutes in a row (09:52 to 10:00 on 2026-12-15, 30 to 68 s each) before any task was built. Each review edits only its own task file and moves it.

## Done when (automated)

- [ ] In exec mode, plan start runs the members' readiness reviews as background jobs, up to the run's job count (4 by default, 1 under `--steady`), and prints each member's result line in member order once its review ends; the counts and held lines after the loop are the same as today. `bash docs/tests/test-human-test.sh`
- [ ] A review that fails or ends with no stamp counts as it does today and does not stop the others. `bash docs/tests/test-human-test.sh`
- [ ] With one member, or `--steady`, the reviews run one at a time as today. `bash docs/tests/test-human-test.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: background jobs in the shell rather than one orchestrating session, because exec mode has no orchestrator.
- Decided: results print in member order, because a person reads the list against the plan.
- Each job writes its verdict and its `SPRINTBIAS_GATE_*` results to its own result file and buffers its stderr (conflict and warning lines), printed in member order; globals are read from those files, not the shell.
- Reviews can touch other files: `sprintbias_hold_open_questions` files a decision task, `sprintbias_ensure_reciprocal` edits a neighbor's Depends on line, and the gate contract allows `newtask`. Each such write goes through `sprintbias_lock` or runs after the jobs end, in member order, so no two reviews edit one file at once.
- `plan-start.sh` takes the run's job count and `--steady` from the `work` that called it.
- Expected gain: about 5.5 of 8.2 minutes per ten-member plan start.
- Source: plan 76's run journal, 2026-12-15; breaker review of plan 77.

## References

src/docs/sprintbias/scripts/plan-start.sh (the gate loop over MOVE_PATHS)
src/docs/sprintbias/scripts/gate-lib.sh (`sprintbias_gate_review`, `sprintbias_gate_parallel`)

## Grounding

**Touching:** src/docs/sprintbias/scripts/plan-start.sh, src/docs/sprintbias/scripts/gate-lib.sh, docs/tests/test-human-test.sh, CHANGELOG.md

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

# Task 806: work with several ids claims each task before it moves, and orders by Depends on

**Feature**: none
**Created**: 2026-12-07
**Plan**: none
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`./sprint.sh work 12 13` must never let two runs work one task. Today `_named_resolve` (work-lib.sh) moves #12 into doing/ while it resolves the list, then runs the readiness check for #13, which can take minutes, before anything launches. A queue `work` started in that window sees #12 in doing/ with no `task_started` event, reads "its last run is over" (`sprintbias_run_live` in lib.sh), and resumes it too. Separately, `work` keeps the typed order: `work 13 12` holds #13 as unproven when it depends on #12, while `work 12 13` runs both, so the result depends on typing order.

## Done when (automated)

- [ ] From the moment a named run moves a task into doing/, a second `work` run reads that task as held by a live run and leaves it alone: `bash docs/tests/test-work-parallel.sh`
- [ ] `work 13 12` and `work 12 13` give the same result when #13 depends on #12: the prerequisite runs first: `bash docs/tests/test-work-parallel.sh`
- [ ] A named run that ends early (error, Ctrl-C) leaves no claim that holds a task forever: the next run resumes it: `bash docs/tests/test-work-parallel.sh`

## Signoff (human)

## Notes

- Decided: the claim reuses the run journal `sprintbias_run_live` already reads (write the run's `run` event and a per-task claim before the first move), because one liveness test then serves queue runs, named runs and plan check.
- Decided: order named ids by Depends on before resolving, the same rule `ship` uses for several ids (ship.sh), because both commands then read the list the same way.
- The maintainer's condition for several ids (task 801): agents never collide.

## References

docs/tasks/review/801-work-takes-several-task-ids.md
docs/sprintbias/scripts/work-lib.sh
docs/sprintbias/lib.sh
docs/guides/command-matrix.md

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/lib.sh, docs/tests/test-work-parallel.sh

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

# Task 897: Fast mode builds in parallel and runs tests that share data one at a time

**Feature**: none
**Created**: 2026-12-11
**Plan**: 68
**From plan**: none
**Depends on**: 945, 937
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

In a client project's `--fast` run (4 jobs), two tasks ran the API tests at once against one shared test database and broke each other ("relation users does not exist", stray 500s); the run filed two bugs for one setup gap. Each job already gets `SPRINTBIAS_SLOT` so a project's tests can keep data apart, and tasks that list the same **Tests** script already take turns, but two different test commands on one database collide, and only `help work` names the slot. Building and review are most of a run and tests are short, so the fix keeps building parallel and has only overlapping tests take turns.

## Done when (automated)

- [ ] One pure function in `lib.sh` marks the overlap: given the queued task files and the project's test roots, it prints the tasks with **Tests** when no file under the test roots reads `SPRINTBIAS_SLOT`, and nothing when one does. Section 3 of `docs/tests/lib-work-parallel.sh` calls it on a fixture folder both ways, with no `work` run. `bash docs/tests/test-work-parallel.sh`
- [ ] Before a parallel run starts its jobs, work prints that function's result as one line naming the marked tasks and the fix ("Tests share data across jobs: #12, #15 test one at a time (read SPRINTBIAS_SLOT in your test setup to run them in parallel)"). One existing end-to-end case in `lib-work-parallel.sh` gains one check line for it. `bash docs/tests/test-work-parallel.sh`
- [ ] Marked tasks still build in parallel, and their test runs take turns behind one test lock: the landing proof and the plan's test task take it in the harness, and a worker's session receives its **Tests** commands already wrapped by `docs/sprintbias/scripts/turn.sh <command>`, which holds the lock for the command's life and passes its exit code through. Unmarked tasks run their tests unwrapped. A unit case runs two `turn.sh` processes against each other, each appending start and end lines to one file, and checks the lines never interleave; a third whose holder is killed mid-command proceeds. It checks order in the file, never elapsed seconds. `bash docs/tests/test-work-parallel.sh`
- [ ] `help work` says in one line how parallel tests run (slot-aware in parallel, otherwise one at a time) and how to opt in. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: build in parallel and serialize only the test runs of marked tasks, because building and review take most of a run and a short wait for tests keeps the parallel speed.
- Decided: `SPRINTBIAS_SLOT` in the test roots is the one signal, with no config key and no profile question, because the start-of-run line names the opt-in and a search needs no upkeep.
- Decided: the harness wraps a worker's **Tests** commands with `turn.sh`, because a must-happen step belongs to the harness, not to the worker's judgment.
- Decided: the test lock follows the `sprintbias_run_lock` pattern in `lib.sh` (a PID owner, a liveness check, a dead holder taken over at once), because one lock pattern is easier to trust than a new one; the ID allocation lock steals after about 5 s, which a test run outlasts.
- Decided: every check is a unit case or one line on an existing end-to-end case, because `test-work-parallel.sh` is among the slowest suite scripts (#937) and was flaky (#945); a new full `work` run would grow both.
- Depends on #945, which fixes the same test script.
- A worker's neighbor test runs unwrapped; the landing proof always runs behind the lock, so the proof stays clean.
- #898 relaxes holding tasks apart on shared docs and is separate.

## References

src/docs/sprintbias/lib.sh (sprintbias_lane_slot, the lane grouping near PARALLEL_SHARED_FILES)
src/docs/sprintbias/scripts/work.sh
src/docs/sprintbias/help/work.md
docs/tests/test-work-parallel.sh

## Grounding

**Touching:** src/docs/sprintbias/lib.sh, src/docs/sprintbias/scripts/work.sh, src/docs/sprintbias/scripts/work-lib.sh, src/docs/sprintbias/scripts/turn.sh (new), src/docs/sprintbias/help/work.md, docs/tests/lib-work-parallel.sh, CHANGELOG.md

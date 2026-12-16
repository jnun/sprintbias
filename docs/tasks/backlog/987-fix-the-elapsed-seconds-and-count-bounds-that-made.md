# Task 987: Fix the elapsed-seconds and count bounds that made the suite flaky at plan close

**Feature**: none
**Created**: 2026-12-15
**Plan**: 77
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-pty.sh, bash docs/tests/test-work-forks.sh, bash docs/tests/test-work-landing.sh, bash docs/tests/test-live-progress.sh, bash docs/tests/test-person-only.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

The flakes that held plan closes since plan 71 were checks that bound elapsed seconds or a resource count and lost under `run-all.sh`'s parallel load: `test-pty.sh` ("capture ends within 5 s", #954), `test-work-forks.sh` (a fork count over 318, #934 and #974, bug 25), `test-work-landing.sh` ("Ctrl-C: work took 20s", #957), `test-live-progress.sh` (bug 23), `test-person-only.sh` (#944) and `test-work-parallel.sh` (#945, #955, bug 24). Each was widened one at a time, and the same scripts came back at the next close. `docs/guides/running-tests.md` ### Timing already says the rule: assert event order, and check a duration the code promises against a margin a loaded machine meets.

## Done when (automated)

- [ ] Each check in these six scripts that bounds elapsed seconds or a process or fork count asserts event order, or a margin tied to the behavior it guards (a hang is minutes, so a bound in tens of seconds), per `docs/guides/running-tests.md` ### Timing; ## Completed lists each changed check beside what now proves it. `bash docs/tests/test-pty.sh`
- [ ] `test-work-forks.sh` counts the forks the code under test makes, not the test's own polling, so machine load cannot change the count. `bash docs/tests/test-work-forks.sh`
- [ ] Each of the six scripts passes three times in a row while a second copy of itself runs alongside; ## Completed records the runs. Bugs 23, 24 and 25 close with a line naming this task. `bash docs/tests/test-work-landing.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: these six scripts, because they are every script that held a plan close from plans 71 to 75; another script that flakes later goes through the fix pass as today.
- Decided: run each beside a copy of itself, not two full suites, because that is the contention that broke them and it costs minutes, not a suite pass.
- #978 guards fixed sleeps; this task fixes the time and count bounds, the class that actually flaked.
- Source: fix tasks #934, #944, #945, #954, #955, #957, #974; bugs 22 to 25; breaker review of plan 77.

## References

docs/guides/running-tests.md (## Unit Script Contract: Timing)
docs/tests/lib-work-stub.sh (`wait_for`)
docs/bugs/23-*.md, docs/bugs/24-*.md, docs/bugs/25-*.md

## Grounding

**Touching:** docs/tests/test-pty.sh, docs/tests/lib-pty.sh, docs/tests/test-work-forks.sh, docs/tests/test-work-landing.sh, docs/tests/test-live-progress.sh, docs/tests/test-person-only.sh, docs/tests/lib-work-parallel.sh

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

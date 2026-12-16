# Task 977: A flaky test outside the plan's own files no longer holds the plan's close; its fix is filed to backlog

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

A plan's test task (`sprintbias_plan_test_run` in `signoff-lib.sh`) counts a flaky test, one that failed and then passed its rerun alone, as a failure: the fix pass files a fix task that joins the plan, the test task goes back to next/, and the next round reruns the member commands and the full suite. Many of these flakes are known debt the plan did not cause: an open flaky bug or fix task already names the same command (bugs 22 to 25 in `docs/bugs/`). On 2026-12-14 such flakes cost about 131 minutes (plan 74's #954, #955, #956 and #957 with three extra suite passes, and plan 75's #974), while plan 75's #975 and #973 were real slot races in a member's code and had to hold.

## Done when (automated)

- [ ] A flaky result (failed, then passed its rerun alone) holds the plan's close as today unless it is known debt: an open flaky bug in `docs/bugs/` or an open fix task for the same command (`_sprintbias_open_fix_for`) existed before this close began. Known debt does not hold: the test task passes, its Proof line names it (`· known flaky, not this plan's: <cmd> → #N`), and its open fix task or bug gets the new failure lines. `bash docs/tests/test-work-plan-close.sh`
- [ ] A first-seen flaky result holds the plan as today, even when its failure lines name no file and no member's **Tests** runs it: a fixture where a member changed `lib.sh`, a script it does not list flakes with lines naming no file, and no bug exists, keeps the test task in next/ with a fix task. `bash docs/tests/test-work-plan-close.sh`
- [ ] A hard failure (failed again on its rerun) always holds. `bash docs/tests/test-work-plan-close.sh`
- [ ] A full-suite flaky script (`sprintbias_suite_failures`) follows the same rule, and the run's sign-off names each known-debt flake with its open fix task or bug. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Consequence: a plan can close with a known flaky test (one with an open bug or fix task from before this close) named on its Proof line, was every flaky test held the plan until fixed, because known debt carries no news about the plan's work and cost about 131 minutes on 2026-12-14. Decided by the person, 2026-12-15.
- Decided: only known debt passes, not "owned by no member", because failure lines rarely name a path (`_sprintbias_fail_files` needs a folder in it), so ownership by files almost never fires and a new race in a member's shared code would read as unowned; `run-all.sh` also counts a passing-alone script as green, so the release gate would not catch it either.
- Decided: hard failures never pass, because a test that fails twice is red, not flaky.
- #978 and #987 remove the flakes' causes; as they land, the known-debt list shrinks and this rule passes fewer tests.
- Source: run journals of 2026-12-14; breaker review of plan 77, 2026-12-15.

## References

src/docs/sprintbias/scripts/signoff-lib.sh (`sprintbias_plan_test_run`, `sprintbias_fix_pass`, `_sprintbias_fix_owner`, `sprintbias_suite_failures`)
src/docs/sprintbias/scripts/work-lib.sh (`_plan_test_task`, `_plan_test_joined`)
src/docs/sprintbias/scripts/flaky-lib.sh (reruns)
src/docs/sprintbias/guides/test.md (flaky tests and the fix pass)
src/DOCUMENTATION.md (the plan's test task)

## Grounding

**Touching:** src/docs/sprintbias/scripts/signoff-lib.sh, src/docs/sprintbias/scripts/work-lib.sh, src/docs/sprintbias/guides/test.md, src/DOCUMENTATION.md, docs/tests/test-work-plan-close.sh, CHANGELOG.md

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

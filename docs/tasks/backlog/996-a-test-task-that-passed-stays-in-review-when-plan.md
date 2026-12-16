# Task 996: A test task that passed stays in review when plan check adds a command it already ran

**Feature**: none
**Created**: 2026-12-15
**Plan**: none
**From plan**: none
**Depends on**: none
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

On 2026-12-15 plan 76's test task #980 went green on its second pass and landed in review/. Five seconds later a `./sprint.sh plan check 76` sent it back to next/ with its Proof line cleared. The first, red pass had filed fix task #995 and added 995 to #980's **Depends on**, but it left **Tests** without #995's command, `bash docs/tests/test-work-resume.sh`. The green pass ran that command first, then everything else. When plan check refreshed the test task (`sprintbias_plan_ensure_test_task` in signoff-lib.sh), it added the command to **Tests**, counted that as a changed command set, and reopened a task whose own Proof line already named that command. Each false reopen costs a full rerun of the plan's tests (about 11 minutes here) before `ship plan:N`.


## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names, in backticks,
     the targeted test that proves it: the test file, class or case, with its
     filter arguments (`bash docs/tests/test-login.sh`,
     `docs/tests/ios_test.sh --only RetryAfterTests`). The whole-codebase
     suite runs on its own, outside the task (the platform suite, and before
     a release). An example stands for its class (other formats, re-runs,
     empty input). -->

- [ ] A test task in review/ whose Proof line already names every command in its refreshed **Tests** stays in review/ with its Proof line, and only the field is rewritten. `bash docs/tests/test-work-plan-close.sh`
- [ ] A refresh that adds a command the Proof line does not name still clears the Proof and moves the task to next/, as today. `bash docs/tests/test-work-plan-close.sh`
- [ ] The red path that files fix tasks writes each fix's **Tests** command into the test task's **Tests**, in the same step that adds the fix to **Depends on**, so the field matches what the next pass runs. `bash docs/tests/test-work-plan-close.sh`
- [ ] The run's closing `▸ Done:` line does not count a test task's first, red pass as skipped. When it rejoins and lands, it counts once, as completed. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None. The scripts prove it.

## Notes

- Seen in plan 76's run `docs/tmp/run-work-20261215-155500-pipeline23199-1.jsonl`. #980 landed at 22:43:35Z (task_landed, folder review) and its file in next/ was rewritten at 22:43:44Z. The run's summary read `2 completed, 0 failed, 0 incomplete, 1 skipped`. The skip is #980's red pass, still an entry in TASK_FILES (work.sh, the `▸ Done:` line).
- The plan's stamp `docs/tmp/plan-test-76.pass` still matched the code fingerprint after the reopen. The proof was current, and only the field comparison sent it back.

## References

docs/sprintbias/scripts/signoff-lib.sh (`sprintbias_plan_ensure_test_task`, `sprintbias_plan_test_run`, `sprintbias_write_proof`)
docs/sprintbias/scripts/plan-check.sh (calls the refresh)
docs/sprintbias/scripts/work.sh (the `▸ Done:` count)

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

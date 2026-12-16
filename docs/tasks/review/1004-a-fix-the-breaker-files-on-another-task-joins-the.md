# Task 1004: A fix the breaker files on another task joins the live run, so tasks waiting on it are not stranded

**Feature**: none
**Created**: 2026-12-16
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

In plan 78's run on 2026-12-15, #991's breaker found a failure in #990's `bash docs/tests/test-release.sh`. The fix pass filed #1002 on #990, held #990 with `**Held**: fix #1002`, and left #1002 in backlog/. #992, #993 and the test task #997 depended on #990, so the run ended with all three waiting on a fix that nothing had started. When a plan's test task fails, its fix tasks join the run (`_plan_test_joined`). A fix the breaker files during a plan run is left out.


## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names, in backticks,
     the targeted test that proves it: the test file, class or case, with its
     filter arguments (`bash docs/tests/test-login.sh`,
     `docs/tests/ios_test.sh --only RetryAfterTests`). The whole-codebase
     suite runs on its own, outside the task (the platform suite, and before
     a release). An example stands for its class (other formats, re-runs,
     empty input). -->

- [x] In a plan run, a fix task the fix pass files from a landing step (breaker or proof) on a member of the run's plan moves to next/ and joins the live run's pool, the same way the test task's fixes join through `_plan_test_joined`. The held member's dependents run once the fix lands with a proof. `bash docs/tests/test-work-plan-close.sh`
- [x] A fix filed outside a plan run, or on a task outside the run's plan, stays in backlog/ as today. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None. The scripts prove it.

## Notes

- Seen in `docs/tmp/run-work-20261215-*` for plan 78: `Added to plans this run: #1002 → plan 78 (fix for #990)`, then `3 dependent task(s) on hold`, then `Next: ./sprint.sh status`.
- Decided: reuse the path test-task fixes already take, so a plan run has one way for a fix to join.

## References

src/docs/sprintbias/scripts/work.sh, src/docs/sprintbias/scripts/work-lib.sh (`_plan_test_joined`, `_pool_add`), src/docs/sprintbias/lib.sh (`sprintbias_fix_pass`)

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

## Completed

**Summary**: In a plan run, a fix the fix pass files from a landing step (breaker or proof) on a member of the run's plan now moves to next/ stamped READY and joins the live pool, so the held member's dependents run once it lands.

### Files changed
src/docs/sprintbias/scripts/work-lib.sh
src/docs/sprintbias/scripts/work.sh
src/docs/sprintbias/scripts/signoff-lib.sh
docs/tests/test-work-plan-close.sh

### Decided
- Decided: one helper, `sprintbias_fix_to_next` (signoff-lib.sh), stamps and moves a fix for both the test task's red pass and the landing steps, so a plan run has one way for a fix to join.
- Decided: `_take_plan_fixes` (work-lib.sh) runs in the parent's poll loop after any progress and picks plan members that joined since the run started, sit in backlog/, carry **Found by**, and whose **Fixes** names a member; the landing job runs in a subshell, so the parent reads the plan file rather than the fix pass's variables.
- Decided: an unattributed plan fix (**Fixes**: none) stays in backlog/, because it holds no member and strands nothing.

### Tests
- `bash docs/tests/test-work-plan-close.sh`: 196 passed, 0 failed (bash and /bin/bash); Test 16b's join checks fail with the call removed.

**Proof**: 2026-12-16 · bash docs/tests/test-work-plan-close.sh · pass

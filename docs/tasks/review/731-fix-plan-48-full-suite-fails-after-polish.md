# Task 731: Fix plan 48: full suite fails after polish

**Feature**: none
**Created**: 2026-11-29
**Plan**: 48
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-finish-rule.sh, docs/tests/test-plan-think-report.sh, docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

Plan 48's full suite failed at sign-off on 2026-11-29. The failure matched no
member's files, so it may predate the plan. The failing output is under
## Test log. Fix it in this task; the plan signs off once the suite is green.

## Done when (automated)

- [ ] Add a test that fails on this, then make it pass: Full suite `bash docs/tests/run-all.sh` fails after polish: > Passed: 51  Failed: 0 >   PASS: duplicate ### Fixed fails >   PASS: empty ### Fixed before anot... (`bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-plan-think-report.sh`, `bash docs/tests/test-profile.sh`)
- [ ] The failing tests pass: `bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-plan-think-report.sh`, `bash docs/tests/test-profile.sh`

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/48-audit-smaller-positive-one-source-per-rule.md

## Test log

- 2026-11-29 · full suite failed at plan 48 sign-off (no member matched):

```
Full suite `bash docs/tests/run-all.sh` fails after polish:
> Passed: 51  Failed: 0
>   PASS: duplicate ### Fixed fails
>   PASS: empty ### Fixed before another heading fails
>   PASS: empty heading at end of file fails
>   PASS: duplicate ### Fixed with a trailing space fails
>   PASS: duplicate ### Fixed with a doubled space fails
>   PASS: duplicate ### Fixed in a CRLF file fails, named without CR
>   PASS: a second ## Unreleased fails
>   PASS: duplicate ### Fixed in another case fails
>   PASS: duplicate ### Fixed with closing hashes fails
> Results: 13 passed, 0 failed
> Test 11: a chat that fails is not counted done and is offered again
>   PASS: tally: failed named, offered again
>   PASS: a failed chat: rc non-zero
> Test 18: q after a failed chat still exits non-zero
>   PASS: q after failure: tally
>   PASS: q after failure: rc 1
> Test 2: a failed glean keeps the copy
>   PASS: glean fail: copy stands
>   PASS: glean fail: says so
>   PASS: glean fail: report still deleted
>   PASS: n: failed newplan shows its error
>   PASS: n: sweep goes on after a failure
> Results: 316 passed, 0 failed
> Test 2: sprintbias_run_checks runs them and reports failures
>   PASS: A failure returns 1
>   PASS: Lists the failing lines
>   PASS: A timeout fails
>   PASS: Fail: resumes the worker
>   PASS: Repaired: no failing line
>   PASS: Still failing: said so
>   PASS: Still failing: lands in review/
>   PASS: Task 100 carries the failing line
>   PASS: Timeout: filed as a failure
>   PASS: A failure exits non-zero
>   PASS: A failure prints the rule and command
>   PASS: A failure keeps the task in review/
>   PASS: One task: a failure exits non-zero
>   PASS: A pass rewrites the failing line
>   PASS: test.md example: a joined query fails the check
```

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

<!-- sb:hint
AI: task-writing guidance is in docs/sprintbias/ai/task-creation.md
-->

## Completed

**Summary**: The full suite failed under an agent's shell, where SIGPIPE starts ignored: `tr -d '\r' < file | grep -q …` printed "tr: stdout: Broken pipe" when grep stopped early, which failed the gate-render and dead-pointer checks. Fixed in place: grep reads the file directly (lib.sh sprintbias_invariants line, the Policy/Build check; profile.sh Policy check), and `_sprintbias_sig_default` now resets SIGPIPE with SIGINT and SIGQUIT for every proof and suite command.

### Decided
- Decided: closed on the existing test, because the failure it reports is gone and the test proves it.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/profile.sh

**Proof**: 2026-11-29 · bash docs/tests/test-finish-rule.sh; bash docs/tests/test-plan-think-report.sh; bash docs/tests/test-profile.sh · pass

**Polished**: 2026-11-29 · 0 fixed · 0 filed

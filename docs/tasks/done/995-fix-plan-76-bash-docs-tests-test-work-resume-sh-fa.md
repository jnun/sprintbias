# Task 995: Fix plan 76: bash docs/tests/test-work-resume.sh fails

**Feature**: none
**Created**: 2026-12-15
**Plan**: 76
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-work-resume.sh` exited 1 in the full suite. Fix what it reports: the code when the code is wrong, the test when the test is wrong. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: resume: the worker runs again (expected '2', got '1')
        ▸ script FAIL (test-work-resume.sh) exit=1 · 168s · 71s CPU

## Done when (automated)

- [x] `bash docs/tests/test-work-resume.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/76-runs-spend-time-on-work-they-can-do-blame-resume-a.md

## Grounding

**Touching:** none (verification only; the test fix is already in the working tree)
**Sources:** `docs/tests/test-work-resume.sh` (resume behavior of `work`), `docs/sprintbias/scripts/work.sh` (proof-first resume, #966)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- The failing check expected a second worker session; #966 (plan 76, in review/) made a held task with ## Completed and now-passing **Tests** land by proof alone → the test follows the code, as #966 intends.

## Test log

- 2026-12-15 · fix pass round 2 of plan 76: `bash docs/tests/test-work-resume.sh` exited 1 in the full suite:

```
        FAIL: resume: the worker runs again (expected '2', got '1')
        ▸ script FAIL (test-work-resume.sh) exit=1 · 168s · 71s CPU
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
- 2026-12-15 · bug report docs/bugs/36-failing-test-bash-docs-tests-test-work-resume-sh-p.md closes when this lands
- 2026-12-15 · fix pass round 3 of plan 76: `bash docs/tests/test-work-resume.sh` failed: expected its Ctrl-C case passes when another copy of the script runs at the same time, got "FAIL: Ctrl-C: work says it was interrupted (missing: ▸ Interrupted)" in both copies. In one copy the INT never reached work, so the stub's 60 s hang ran out, then a resume, and the run ended "incomplete". In the other, work's output stopped after the provider line. One copy alone passes. again:

      expected: its Ctrl-C case passes when another copy of the script runs at the same time
      actual: "FAIL: Ctrl-C: work says it was interrupted (missing: ▸ Interrupted)" in both copies. In one copy the INT never reached work, so the stub's 60 s hang ran out, then a resume, and the run ended "incomplete". In the other, work's output stopped after the provider line. One copy alone passes.
      found by the breaker on #995

The breaker's probe:

```
for i in 1 2; do (bash docs/tests/test-work-resume.sh > /tmp/par-$i.log 2>&1) & done; wait
grep -E "FAIL|Results" /tmp/par-*.log
# par-1: FAIL: Ctrl-C: work says it was interrupted (missing: ▸ Interrupted) · 141 passed, 1 failed
# par-2: same
```


## Questions

**Status: READY**

## Completed

**Summary**: The failure was the old Test 2c check expecting a second worker session, which #966's proof-first resume made wrong; the check now expects the proof to land the task with no new session, and the script passes.

### Decided
- Decided: the test is wrong and the code is right, because #966 (plan 76) deliberately proves a held task with ## Completed first and lands it without a session when its **Tests** pass; the check at `docs/tests/test-work-resume.sh:179` now expects one call, not two.
- Decided: no product file changes, because the test edit (tagged #966) was already in the working tree when this task started; this task verified it and changed nothing.

### Edges found
- Ordering: the full suite ran between #966's change to `work.sh` and the matching test edit, so the old expectation (2 calls) ran against the new code.
- Tracking: #966's ### Files changed omits `docs/tests/test-work-resume.sh`, which carries its `(#966)` edit; left for that task's owner.
- Again and after (breaker): two copies of `test-work-resume.sh` run at once fail its Ctrl-C case (2 of 2 tries), while one copy alone passes (3 of 3, also under `/bin/bash` and with every core busy); filed below.

### Checks run
- `bash docs/tests/test-work-resume.sh`: 142 passed, 0 failed (two runs, to check that it isn't flaky).

### Files changed

### Rules checked
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-work-resume.sh:179: with `_proof_first` forced off in a scratch copy, it fails "expected '1', got '2'")
- Each test case names the failure it guards — pass (docs/tests/test-work-resume.sh:173)
- Log a failing test under ## Test log, explain and fix it — pass (task ## Test log, ### Decided)
- Unit Script Contract: Bash 3.2 safe — pass (`/bin/bash docs/tests/test-work-resume.sh`: 142 passed)
- The still-failing resume is still covered after 2c dropped it — pass (docs/tests/test-work-landing.sh:353, Test 11 "…then one resume session")

### Outside failures
- `bash docs/tests/test-work-resume.sh` — expected: its Ctrl-C case passes when another copy of the script runs at the same time; actual: "FAIL: Ctrl-C: work says it was interrupted (missing: ▸ Interrupted)" in both copies. In one copy the INT never reached work, so the stub's 60 s hang ran out, then a resume, and the run ended "incomplete". In the other, work's output stopped after the provider line. One copy alone passes. → #995
```
for i in 1 2; do (bash docs/tests/test-work-resume.sh > /tmp/par-$i.log 2>&1) & done; wait
grep -E "FAIL|Results" /tmp/par-*.log
# par-1: FAIL: Ctrl-C: work says it was interrupted (missing: ▸ Interrupted) · 141 passed, 1 failed
# par-2: same
```

**Breaker**: 7 cases tried · 0 fixed · 1 filed · $0.63

**Proof**: 2026-12-15 · bash docs/tests/test-work-resume.sh · pass

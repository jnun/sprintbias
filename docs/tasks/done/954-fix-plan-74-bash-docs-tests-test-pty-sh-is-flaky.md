# Task 954: Fix plan 74: bash docs/tests/test-pty.sh is flaky

**Feature**: none
**Created**: 2026-12-14
**Plan**: 74
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-pty.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-pty.sh` failed, then passed on its rerun (flaky: failed in the full suite, then passed alone). A test that fails only sometimes hides real failures and trains everyone to ignore a red run. Find what makes it flaky (timing, order, shared state) and fix it, or delete it when another test proves the same behavior. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: leftover reparented: capture ends within 5 s of the limit (10s)
        FAIL: leftover own session: capture ends within 5 s of the limit (10s)
        ▸ script FAIL (test-pty.sh) exit=1 · 50s · 11s CPU

## Done when (automated)

- [x] `bash docs/tests/test-pty.sh` passes on every run, or it is deleted and the test that proves the same behavior is named here.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/74-a-faster-suite-and-a-fix-pass-that-reads-every-com.md

## Grounding

**Touching:** docs/tests/test-pty.sh
**Sources:** `docs/tests/` (the platform suite), `docs/guides/running-tests.md` (how tests are written and run)
**Standards:** `docs/guides/running-tests.md` → Timing: a duration the code promises (a timeout) is checked against a margin a loaded machine still meets
**Terms:**
- None.
**Conflicts:**
- The test's 5 s margin past the limit departs from the Timing rule (a loaded machine misses it) → the work widens it to the rule.

## Test log

- 2026-12-14 · fix pass round 1 of plan 74: `bash docs/tests/test-pty.sh` flaky: failed in the full suite, then passed alone:

```
        FAIL: leftover reparented: capture ends within 5 s of the limit (10s)
        FAIL: leftover own session: capture ends within 5 s of the limit (10s)
        ▸ script FAIL (test-pty.sh) exit=1 · 50s · 11s CPU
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
- 2026-12-14 · bug report docs/bugs/32-flaky-test-bash-docs-tests-test-pty-sh-plan-74.md closes when this lands

## Completed

**Summary**: The four leftover checks in test-pty.sh now take a capture that ends in under 30 s past a 3 s limit as a pass; the old bound was 5 s past the limit, which a loaded machine missed.

Checks run: `bash docs/tests/test-pty.sh` alone (29 passed, each capture 3 s) and with 40 CPU hogs running (29 passed, each capture 4 s).

- [x] `bash docs/tests/test-pty.sh` passes on every run (the test is kept; nothing was deleted).

### Files changed
docs/tests/test-pty.sh

### Decided
- Decided: widen the leftover bound from "5 s past the limit" (≤ 8 s) to "under 30 s", the same bound Test 1 uses, because the hang this check guards against is a capture held by the 900+ s leftover sleep. Any bound far below that proves the behavior, and a busy machine meets it (running-tests.md ### Timing).
- Decided: keep the cleanup in `pty_run` as it is, because the extra time comes from the outside-the-tree search (`lsof` plus `ps -E`) running slowly at load average 50–96. That search finished in under 1 s per step in a CPU-load probe, and there is no fault in the cleanup to fix.

### Edges found
- timing: under the full parallel suite, only the reparented and own-session cases ran over. They are the two that need the lsof/marked-pid search, and both took 10 s.

### Rules checked
- Timing: a promised duration is checked against a margin a loaded machine meets — pass (docs/tests/test-pty.sh:82; 4 parallel copies with 3×ncpu `yes` hogs each passed, captures 4 s)
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-pty.sh:82-86; with `_pty_holders` blinded, "no process left" fails for reparented and own session; a held capture waits on the 943 s `sleep 9$LEFT`, far past 30 s)
- Each test sets up what it needs and runs without network or clock — pass (docs/tests/test-pty.sh:29-32)

**Breaker**: 5 cases tried · 0 fixed · 0 filed (3 runs alone, 4 parallel runs under CPU load, 2 mutations of lib-pty.sh in scratch; only change: reflowed the header comment at docs/tests/test-pty.sh:10-14) · $0.57

**Proof**: 2026-12-14 · bash docs/tests/test-pty.sh · pass

## Questions

**Status: READY**

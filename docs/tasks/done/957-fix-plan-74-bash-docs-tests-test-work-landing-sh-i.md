# Task 957: Fix plan 74: bash docs/tests/test-work-landing.sh is flaky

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
**Tests**: bash docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-work-landing.sh` failed, then passed on its rerun (flaky: failed in the full suite, then passed alone). A test that fails only sometimes hides real failures and trains everyone to ignore a red run. Find what makes it flaky (timing, order, shared state) and fix it, or delete it when another test proves the same behavior. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: Ctrl-C: work took 20s to end
        ▸ script FAIL (test-work-landing.sh) exit=1 · 170s · 44s CPU

## Done when (automated)

- [x] `bash docs/tests/test-work-landing.sh` passes on every run, or it is deleted and the test that proves the same behavior is named here.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/74-a-faster-suite-and-a-fix-pass-that-reads-every-com.md

## Grounding

**Touching:** docs/tests/test-work-landing.sh
**Sources:** `docs/tests/` (the test suite), `docs/guides/running-tests.md` (how we prove work)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-14 · fix pass round 3 of plan 74: `bash docs/tests/test-work-landing.sh` flaky: failed in the full suite, then passed alone:

```
        FAIL: Ctrl-C: work took 20s to end
        ▸ script FAIL (test-work-landing.sh) exit=1 · 170s · 44s CPU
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
- 2026-12-14 · bug report docs/bugs/34-flaky-test-bash-docs-tests-test-work-landing-sh-pl.md closes when this lands

## Questions

**Status: READY**

## Completed

**Summary**: The Ctrl-C check in test-work-landing.sh now sends INT once the session's hang command runs, stops its clock at work's exit, and allows 30 s against the session's 60 s hang, so suite load no longer fails it.

Cause: alone, Ctrl-C ends work in about 4 s; the full suite runs this script about 4× slower (170 s wall, 44 s CPU). The test read its clock only after three more process scans (`has`, `left`, `pgrep`), so the reported 20 s counted those scans as well as the real stop, against a 20 s bound.

Checks run:
- `bash docs/tests/test-work-landing.sh` alone: 68 passed, 0 failed.
- Four copies at once, each started as run-all.sh starts a script (SIGINT reset to default), with 8 CPU-bound `yes` processes running: all four 68 passed, 0 failed.
- Done when: the script passes on every run I tried (above); ticked.

New test guard: "Ctrl-C: work ends at once, not when the session would" still guards #629 (work stops the session on Ctrl-C and doesn't wait out its 60 s hang). It now measures only work's own stop.

### Files changed
docs/tests/test-work-landing.sh

### Decided
- Decided: keep the test and fix it, not delete it, because no other script proves that work's own Ctrl-C stops a live session at once.
- Decided: wait for the session's `-fg` hang process (up to 30 s) before sending INT, not a fixed 0.3 s sleep after the ready file, because the stub writes the ready file before it starts the hang, so under load INT could land between the two.
- Decided: the bound is 30 s, half the stub session's 60 s hang, because it still tells "work stopped the session" from "work waited for it" with room for a loaded machine.

### Edges found
- Timing: the clock that checks a stop has to stop at the process's exit. Here it also counted the checks that followed.
- Test harness: a test script started with `&` from a non-interactive shell inherits SIGINT ignored, so work can't trap Ctrl-C and runs to the end (124 s). run-all.sh already resets SIGINT and SIGQUIT (sig_default), so to reproduce by hand, start each copy through that same reset.

### Assumptions
- None.

### Rules checked
- Waits: wait on a condition with a deadline, not a fixed sleep — pass (docs/tests/test-work-landing.sh:51)
- Timing: a promised duration checked against a margin a loaded machine meets — pass (docs/tests/test-work-landing.sh:62)
- Processes: scope process checks to a unique mark — pass (docs/tests/test-work-landing.sh:51)
- Each check fails when the behavior breaks (30 s bound under the 60 s hang) — pass (docs/tests/test-work-landing.sh:62)
- Each test case names the failure it guards — pass (docs/tests/test-work-landing.sh:49)

**Breaker**: 3 cases tried · 0 fixed · 0 filed (alone: 68/68; six copies at once with SIGINT reset as run-all.sh does, under 12 CPU hogs: each 68/68; the `-fg` wait matches only this script's own mark, and work that waits out the 60 s hang still fails the 30 s bound) · $0.39

**Proof**: 2026-12-14 · bash docs/tests/test-work-landing.sh · pass

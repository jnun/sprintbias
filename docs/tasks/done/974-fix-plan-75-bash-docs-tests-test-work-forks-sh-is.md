# Task 974: Fix plan 75: bash docs/tests/test-work-forks.sh is flaky

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-forks.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-work-forks.sh` failed, then passed on its rerun (flaky: failed in the full suite, then passed alone). A test that fails only sometimes hides real failures and trains everyone to ignore a red run. Find what makes it flaky (timing, order, shared state) and fix it, or delete it when another test proves the same behavior. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: the run starts at most half the baseline (319 ≤ 318)
        ▸ script FAIL (test-work-forks.sh) exit=1 · 16s · 8s CPU

## Done when (automated)

- [x] `bash docs/tests/test-work-forks.sh` passes on every run, or it is deleted and the test that proves the same behavior is named here.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/75-proofs-that-fit-the-task-targeted-tests-setup-hold.md

## Grounding

**Touching:** docs/tests/test-work-forks.sh
**Sources:** `docs/tests/` (the test suite), `docs/sprintbias/scripts/work.sh` and `docs/sprintbias/lib.sh` (read only: the run the test counts)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (a test reads the same under any load and order)
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-14 · fix pass round 2 of plan 75: `bash docs/tests/test-work-forks.sh` flaky: failed in the full suite, then passed alone:

```
        FAIL: the run starts at most half the baseline (319 ≤ 318)
        ▸ script FAIL (test-work-forks.sh) exit=1 · 16s · 8s CPU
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
- 2026-12-14 · bug report docs/bugs/35-flaky-test-bash-docs-tests-test-work-forks-sh-plan.md closes when this lands

## Questions

**Status: READY**

## Completed

**Summary**: The process-start count in test-work-forks.sh now leaves out the two kinds of start whose number depends on timing, so it reads the same under any load.

The cause: the count included `sleep` starts from work.sh's `_wait_wake` poll (0.05 s steps until a job exits) and the `ps` lookup in lib.sh's `_sprintbias_marked_pids`, which runs only while a marked process is still alive at sweep time. Both rise with machine load (seen idle 313, under load up to 316, in the full suite 319, limit 318). The DEBUG trap now also records `FUNCNAME[0]`, and the count drops `sleep` and that one `ps`.

Checks run:
- `bash docs/tests/test-work-forks.sh`: before the fix 313 idle, 314 and 316 at times, 1 `ps` and 1 `sleep` more under 10–14 busy loops; after the fix 310 on every run (6 parallel runs under 10 busy loops, plus 4 more runs under load and idle), 7 passed, 0 failed.

### Files changed
docs/tests/test-work-forks.sh

### Decided
- Decided: leave the timing-bound starts out of the count rather than raise the limit, because a higher limit only moves where the flake shows, and the guard is meant to track the run's own work, which these starts don't measure.
- Decided: identify the sweep's lookup by the function it runs in (`FUNCNAME[0]` in the trap), because dropping every `ps` would hide `ps` starts that are a steady cost.

### Edges found
- timing: `_wait_wake` sleeps more poll steps under load (3 idle, up to 5 loaded).
- timing: `_sprintbias_marked_pids` runs `ps` only when a marked process outlives its job's exit, which happens under load (up to 10 sweeps a run).

### Rules checked
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-work-forks.sh:73: the limit check is unchanged; only `sleep` and the sweep's `ps` leave the count)
- Speed is a count of work done, the same under any load (running-tests.md Timing) — pass (docs/tests/test-work-forks.sh:59: 310 on 3 idle runs, 4 parallel runs under 14 busy loops, and 2 runs beside a stream of young orphans that forces the `ps -E` lookup)
- Each test case names the failure it guards — pass (docs/tests/test-work-forks.sh:18)
- Log a failing test under ## Test log and fix it before it lands — pass (## Test log, 2026-12-14 entry)

**Breaker**: 5 cases tried · 0 fixed · 0 filed (idle reruns; parallel runs under load; young orphans forcing `_sprintbias_marked_pids`'s `ps | awk` path five times a run, where the pipeline's `awk` and forks go unseen by the trap on bash 3.2 so the count held at 310; `FUNCNAME[0]` empty at top level under `set -u`; full test rerun, 7 passed) · $0.64

**Test guards**: test-work-forks.sh guards the stubbed work run's process starts (≤ half of the 637 baseline), counted the same on an idle or a busy machine.

**Proof**: 2026-12-14 · bash docs/tests/test-work-forks.sh · pass

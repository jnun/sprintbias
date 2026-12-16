# Task 945: Fix plan 72: bash docs/tests/test-work-parallel.sh is flaky

**Feature**: none
**Created**: 2026-12-13
**Plan**: 72
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-work-parallel.sh` failed, then passed on its rerun (flaky: failed in the full suite, then passed alone). A test that fails only sometimes hides real failures and trains everyone to ignore a red run. Find what makes it flaky (timing, order, shared state) and fix it, or delete it when another test proves the same behavior. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: 762 starts after 761's result, before 763 ends, in 761's slot
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 130s · 216s CPU

## Done when (automated)

- [x] `bash docs/tests/test-work-parallel.sh` passes on every run, or it is deleted and the test that proves the same behavior is named here.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/72-docs-in-step-the-philosophy-shipped-and-a-suite-yo.md

## Grounding

**Touching:** docs/tests/lib-work-parallel.sh
**Sources:** `docs/tests/lib-work-parallel.sh` (the parallel pool suite's sections), `docs/tests/lib-work-stub.sh` (the stub CLI and its STUB_UNTIL hold)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (a timing check compares order, not a fixed pause)
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-13 · fix pass round 3 of plan 72: `bash docs/tests/test-work-parallel.sh` flaky: failed in the full suite, then passed alone:

```
        FAIL: 762 starts after 761's result, before 763 ends, in 761's slot
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 130s · 216s CPU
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
- 2026-12-13 · bug report docs/bugs/31-flaky-test-bash-docs-tests-test-work-parallel-sh-p.md closes when this lands

## Questions

**Status: READY**

## Completed

**Summary**: Section 16 of the parallel pool suite now holds task 763 until 762 starts (STUB_UNTIL) instead of a fixed 15 s pause, so a loaded machine no longer lets 763 end before the freed slot is reused.

Cause: the check needs 762 to start before 763 ends; 763 ran a fixed 15 s, and under full-suite load (216 s CPU in 130 s) stopping 761's session, landing it and launching 762 could take longer. Sections 2b and 2c already avoid this with STUB_UNTIL.

Checks run: `bash docs/tests/test-work-parallel.sh` alone (156 passed, 34 s) and three times under 2x CPU oversubscription (busy loops on every core twice): 156 passed each run.

- [x] `bash docs/tests/test-work-parallel.sh` passes on every run.

### Files changed
docs/tests/lib-work-parallel.sh

### Decided
- Decided: keep the test and hold 763 with STUB_UNTIL_763="work-start 762" (60 s cap), with 761 staying up 90 s after its result (was 60 s), because it still guards #776's slot reuse only when 761's sleep outlasts 763's cap: the breaker found that at 60 s, with the result watch disabled, 761 freed its slot at ~61 s while 763 was still polling, so the order check passed; at 90 s 763 ends first and the check fails. A slow machine only delays both events together.

### Edges found
- timing: a fixed pause that must outlast another job's landing plus launch fails under full-suite CPU load; hold on the event instead.
- timing: an order check whose hold cap (763, 60 s + polling) outlasts the other job's fixed sleep (761, 60 s) passes with the behavior removed; 761 now sleeps 90 s, and with the result watch disabled the check fails.

### Rules checked
- Each check fails when the behavior it proves breaks — fail, fixed (docs/tests/lib-work-parallel.sh:557)
- A timing check compares order, not a fixed pause — pass (docs/tests/lib-work-parallel.sh:557)
- Each test case names the failure it guards — pass (docs/tests/lib-work-parallel.sh:549)
- Each test sets up what it needs, runs without clock dependence — pass (docs/tests/lib-work-parallel.sh:551)
- Again and after: run twice / under load — pass (docs/tests/lib-work-parallel.sh:557)

**Breaker**: 4 cases tried · 1 fixed · 0 filed · $0.61

**Proof**: 2026-12-13 · bash docs/tests/test-work-parallel.sh · pass

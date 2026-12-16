# Task 955: Fix plan 74: bash docs/tests/test-work-parallel.sh is flaky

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

        FAIL: 501 gets one repair round
        FAIL: …whose nudge names the file and the task
        FAIL: …after a findings line naming the overlap
        FAIL: …and the Files line after it passes
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 114s · 159s CPU

## Done when (automated)

- [x] `bash docs/tests/test-work-parallel.sh` passes on every run, or it is deleted and the test that proves the same behavior is named here.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/74-a-faster-suite-and-a-fix-pass-that-reads-every-com.md

## Grounding

**Touching:** docs/tests/lib-work-parallel.sh
**Sources:** `docs/tests/lib-work-parallel.sh` (the parallel pool suite's sections), `docs/tests/lib-work-stub.sh` (the stub CLI and its event waits)
**Standards:** `docs/sprintbias/guides/test.md` → ## Test loop: a check waits on an event, not a fixed sleep (lib-work-parallel.sh header: "Each wait is on an event").
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-14 · fix pass round 2 of plan 74: `bash docs/tests/test-work-parallel.sh` flaky: failed in the full suite, then passed alone:

```
        FAIL: 501 gets one repair round
        FAIL: …whose nudge names the file and the task
        FAIL: …after a findings line naming the overlap
        FAIL: …and the Files line after it passes
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 114s · 159s CPU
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
- 2026-12-14 · bug report docs/bugs/33-flaky-test-bash-docs-tests-test-work-parallel-sh-p.md closes when this lands
- 2026-12-14 · fix pass round 4 of plan 74: `bash docs/tests/test-work-parallel.sh` failed: expected s7 (a hung breaker past BREAK_TIMEOUT 2 s is killed and its task gets a `**Breaker**: not run` note), got once in 8 copies under 4-way load, "the hung breaker never finished (killed)" and "the task gets a not-run note" read FAIL (a `break-end 701` was logged although its pause is 600 s), and 10 loaded copies of s7 alone then passed. s7 is outside this task's converted sections. again:

      expected: s7 (a hung breaker past BREAK_TIMEOUT 2 s is killed and its task gets a `**Breaker**: not run` note)
      actual: once in 8 copies under 4-way load, "the hung breaker never finished (killed)" and "the task gets a not-run note" read FAIL (a `break-end 701` was logged although its pause is 600 s), and 10 loaded copies of s7 alone then passed. s7 is outside this task's converted sections.
      found by the breaker on #956


## Questions

**Status: READY**

## Completed

**Summary**: Section 19 of the parallel pool suite now holds task 502 running until 501's repair round starts, in place of a fixed 4-second pause that a loaded machine could outrun.

Cause: s19 needs 501 to land while 502 still runs and declares `src/w-501.sh`. `STUB_PAUSE_502=4` gave 502 four seconds; in the full suite 501's work and landing took longer, 502 had landed first, no running task declared the file, so no repair round ran and all four repair checks failed together (the exact four in the Test log).

Checks run:
- `bash docs/tests/test-work-parallel.sh` alone: 150 passed, 0 failed.
- Four copies at once, twice (8 runs under heavier load than the suite slot): each 150 passed, 0 failed.

### Files changed
docs/tests/lib-work-parallel.sh

### Decided
- Decided: fix the wait rather than delete s19, because no other test proves the repair round for an undeclared file a running task declares (#774).
- Decided: 502 waits on the `files-repair` event through the stub's existing `STUB_UNTIL_<id>`, because it ties the order to the event the checks assert and adds no new stub parts; if the repair never comes, the stub's 60 s cap ends 502 and the checks fail plainly.

### Edges found
- timing: a fixed pause standing in for "still running" loses under load. Other sections still use fixed `STUB_PAUSE_<id>` holds (lines 154, 178, 532, 560, 599, 695, 838, 885, 987); none has failed, and their review is out of scope here, because this task fixes the failure the suite named; filed as #956.

### Assumptions
- Bug docs/bugs/33-flaky-test-bash-docs-tests-test-work-parallel-sh-p.md closes when this lands, as the Test log says; left in place.

### Rules checked
- A check waits on an event, not a fixed sleep (test.md ## Test loop; running-tests.md:133) — pass (docs/tests/lib-work-parallel.sh:349)
- Each check fails when the behavior breaks (test.md:11) — pass (docs/tests/lib-work-parallel.sh:349: with no repair round 502 ends at the stub's 60 s cap and the four repair checks fail)
- Each test case names the failure it guards (test.md:17) — pass (docs/tests/lib-work-parallel.sh:77, s19 names #774)
- Assert event order, not elapsed seconds (running-tests.md:135) — pass (docs/tests/lib-work-parallel.sh:349)

**Breaker**: 4 cases tried · 0 fixed · 0 filed · $0.34

**Proof**: 2026-12-14 · bash docs/tests/test-work-parallel.sh · pass

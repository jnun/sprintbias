# Task 975: Fix #961: bash docs/tests/test-work-parallel-plan.sh is flaky

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #961
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel-plan.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-work-parallel-plan.sh` failed, then passed on its rerun (flaky: failed in the full suite, then passed alone). A test that fails only sometimes hides real failures and trains everyone to ignore a red run. Find what makes it flaky (timing, order, shared state) and fix it, or delete it when another test proves the same behavior. It is filed on #961 because its **Tests** runs it. Its failure lines:

        FAIL: claimers starting together over dead holders' locks never share a slot: 3 
        ▸ script FAIL (test-work-parallel-plan.sh) exit=1 · 76s · 150s CPU

## Done when (automated)

- [x] `bash docs/tests/test-work-parallel-plan.sh` passes on every run, or it is deleted and the test that proves the same behavior is named here.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/sprintbias/lib.sh (_sprintbias_slot_take)
docs/tasks/review/961-runs-at-once-on-one-machine-never-share-a-sprintbi.md

## Grounding

**Touching:** docs/sprintbias/lib.sh (_sprintbias_slot_take)
**Sources:** `docs/sprintbias/lib.sh` (test slot locks), `docs/tests/lib-work-parallel.sh` (section 13 slot tests)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-14 · fix pass round 2 of plan 75: `bash docs/tests/test-work-parallel-plan.sh` flaky: failed in the full suite, then passed alone:

```
        FAIL: claimers starting together over dead holders' locks never share a slot: 3 
        ▸ script FAIL (test-work-parallel-plan.sh) exit=1 · 76s · 150s CPU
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

## Completed

**Summary**: A claimer reaping a dead slot lock no longer removes a lock another claimer just linked in, so two runs never share a slot.

The flake was a real race in `_sprintbias_slot_take`, not the test: claimer A reaped a dead lock and released `.reap`; claimer B took `.reap`, reread the lock while it was momentarily missing (empty pid read as "dead"), A linked its live lock in, and B's `rm -f` deleted it, so a third claimer took the same slot. The reaper now removes the lock only when it reads an existing file whose pid is empty or dead; a missing lock is left alone.

Checks run:
- `docs/tmp/scratch/975/stress.sh` (12 claimers over 4 dead locks, the test's case): 6 of 60 rounds shared a slot before; 0 of 100 after, and 0 of 100 with 8 busy-loop CPU hogs.
- `bash docs/tests/test-work-parallel-plan.sh`: 149 passed, 0 failed, three runs in a row.
- `bash docs/tests/test-commands.sh`: every command surfaced.

The existing check "claimers starting together over dead holders' locks never share a slot" guards this; no new test needed.

### Files changed
docs/sprintbias/lib.sh

### Decided
- Decided: fix the lock rather than the test, because the test caught a real double-claim that would let two runs share one test database.
- Decided: no CHANGELOG bullet, because the slot locks (#961) are unreleased and its Fixed bullet already promises runs never share a slot.

### Edges found
- concurrency: reaper rereads a lock another reaper just removed, and removes the fresh lock linked in between (fixed).
- concurrency: a reap lock whose holder died mid-reap can be cleared by two claimers at once, letting two reapers run; needs a claimer killed in the microseconds it holds `.reap`, left as is.

**Proof**: 2026-12-14 · bash docs/tests/test-work-parallel-plan.sh · pass

### Rules checked
- Each check fails when the behavior breaks — pass (docs/tests/lib-work-parallel.sh:904: s13 shared a slot in 6 of 60 stress rounds before the fix, 0 after)
- Log a failing test under ## Test log and fix it before it lands — pass (docs/tasks/doing/975-fix-961-bash-docs-tests-test-work-parallel-plan-sh.md ## Test log; docs/sprintbias/lib.sh:2655)
- Edge cases: again and after, many — pass (docs/sprintbias/lib.sh:2652-2658: dead, empty and missing locks under 24 claimers)
- Each Decided: line holds up — pass (docs/sprintbias/lib.sh:2652: fixing the lock, not the test, matches #961's promise)

**Breaker**: 5 cases tried · 0 fixed · 0 filed · $0.58
- Cases: the author's repro (12 claimers over 4 dead locks, 60 rounds); 24 claimers over 9 dead locks plus an empty lock with 8 CPU hogs (40 rounds, each holder's lock checked to hold its own pid); half the claimers exiting right after claiming while the rest hold (60 rounds, no live lock lost); `bash docs/tests/test-work-parallel-plan.sh` three runs at once (149 passed each); `bash -n` on lib.sh. No defect found.

## Questions

**Status: READY**

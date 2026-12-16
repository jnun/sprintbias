# Task 972: Fix #960: bash docs/tests/test-work-resume.sh fails

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #960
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

`bash docs/tests/test-work-resume.sh` exited 1 in the full suite. Fix what it reports: the code when the code is wrong, the test when the test is wrong. It is filed on #960 because the failure names files it changed. Its failure lines:

        FAIL: the three files wait only through wait_for (expected '', got '/Users/jnun/Projects/sprint/docs/tests/lib-work-parallel.sh:906:             echo "${_sb_slot:-default}" >> "$1/out"; while [ ! -e "$1/go" ]; do sleep 0.05; done' _ "$TMP" 2>> "$TMP/su7.err") &')
        ▸ script FAIL (test-work-resume.sh) exit=1 · 152s · 65s CPU

## Done when (automated)

- [x] `bash docs/tests/test-work-resume.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/tasks/review/960-work-plan-n-runs-its-tasks-in-parallel-by-default.md

## Grounding

**Touching:** docs/tests/lib-work-parallel.sh
**Sources:** `docs/guides/running-tests.md` (the maintainer test ladder), `docs/sprintbias/guides/test.md` (how tests wait and prove work)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-14 · fix pass round 1 of plan 75: `bash docs/tests/test-work-resume.sh` exited 1 in the full suite:

```
        FAIL: the three files wait only through wait_for (expected '', got '/Users/jnun/Projects/sprint/docs/tests/lib-work-parallel.sh:906:             echo "${_sb_slot:-default}" >> "$1/out"; while [ ! -e "$1/go" ]; do sleep 0.05; done' _ "$TMP" 2>> "$TMP/su7.err") &')
        ▸ script FAIL (test-work-resume.sh) exit=1 · 152s · 65s CPU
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

**Summary**: The #961 slot-claim breaker in `lib-work-parallel.sh` now holds its twelve claimers on a fifo they block on, in place of a private sleep-poll loop, so `test-work-resume.sh`'s "wait only through wait_for" guard passes again.

Checks run: `bash docs/tests/test-work-resume.sh` (141 passed, 0 failed); section s13 of `lib-work-parallel.sh` run alone 3 times.

### Files changed
docs/tests/lib-work-parallel.sh

### Decided
- Decided: the test is wrong, not the guard: claimers block on `read -t 60` from a fifo, and the test releases them by writing one line per claimer to its fd 3, closing fd 3 only after every claimer exits, because a blocking read is an event wait, not a poll, and a writer held open lets a claimer slower than the 30 s cap open the fifo and read its line in place of blocking forever. (Breaker re-decided: it was "fd 3 closes to release them all", which hung the suite on a late claimer.)
- Decided: each claimer opens the fifo before it writes its line to `out`, because the test's wait_for counts those lines, so every claimer is attached before the release lines are written.
- Decided: the shared-slot race in `_sprintbias_slot_take` is out of scope, because it is #961's lib.sh code and this task fixes the test-work-resume failure; filed as #973

### Edges found
- again and after: a claimer that reaches the fifo after the 30 s wait_for cap blocked on open with no writer once fd 3 closed, and `wait` hung the suite; fixed: fd 3 writes one line per claimer and stays open until they exit (docs/tests/lib-work-parallel.sh:915).
- race: s13's "claimers … never share a slot" check fails about one run in six (slot 2 or 3 claimed twice), with the old poll loop as well as the fifo; filed as #973.

### Rules checked
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-work-resume.sh:64 still flags a sleep loop; s13 su7 check fails on a shared slot, docs/tests/lib-work-parallel.sh:917)
- Each wait is on an event, not a fixed sleep or poll — pass (docs/tests/lib-work-parallel.sh:911)
- Wait on every command you start; a run ends, never hangs — fail, fixed (docs/tests/lib-work-parallel.sh:915)
- A new test runs in seconds — pass (s13 alone, about 40 s with its whole runs; su7 under 1 s)
- Each Decided: line holds up — fail, fixed (first Decided line re-decided above)

**Breaker**: 6 cases tried · 1 fixed · 0 filed · $0.63

**Proof**: 2026-12-14 · bash docs/tests/test-work-resume.sh · pass

## Questions

**Status: READY**

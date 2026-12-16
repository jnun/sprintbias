# Task 973: Slot claimers over a dead holder's lock sometimes share a slot: the reaper removes a fresh claim

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: 961
**Size**: small
**Dependents**: none
**Parent**: 972
**Fixes**: none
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

Runs that start together after a crash sometimes get the same `SPRINTBIAS_SLOT`, so two runs share ports and data. The #961 breaker in section s13 of `docs/tests/lib-work-parallel.sh` ("claimers starting together over dead holders' locks never share a slot") fails about one run in six, with the old poll loop and with the fifo that replaced it (#972). Likely cause, in `_sprintbias_slot_take` (`docs/sprintbias/lib.sh`): the claimer holding `NAME.reap` reads `NAME` while it is momentarily absent (`pid` empty), another claimer `ln`s a fresh lock, and then the reaper's `rm -f "$f"` deletes that live claim, so a third claimer wins the same slot.

## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names, in backticks,
     the targeted test that proves it: the test file, class or case, with its
     filter arguments (`bash docs/tests/test-login.sh`,
     `docs/tests/ios_test.sh --only RetryAfterTests`). The whole-codebase
     suite runs on its own, outside the task (the platform suite, and before
     a release). An example stands for its class (other formats, re-runs,
     empty input). -->

- [x] Section s13's breaker "claimers starting together over dead holders' locks never share a slot" passes on 20 runs in a row: `for i in $(seq 20); do bash -c '. docs/tests/lib-work-parallel.sh; run_groups "plan s13"' | grep claimers; done` prints 20 PASS lines.
- [x] `_sprintbias_slot_take` removes `NAME` only after the `NAME.reap` holder reads a non-empty pid from it and that pid is dead; a lock it finds absent or empty stays untouched. s13 adds the case "a lock with no pid stays and the claimer moves on to the next slot" (an empty `default` lock: `sprintbias_slot_claim default` gets slot 1 and the empty `default` file is still there).
- [x] `bash docs/tests/test-work-parallel-plan.sh` passes.

## Signoff (human)

## Notes

To repeat it: `for i in $(seq 6); do bash -c '. docs/tests/lib-work-parallel.sh; run_groups "plan s13"' | grep claimers; done`.

The race, in `_sprintbias_slot_take`: claimer A read a dead pid and wins `NAME.reap` after reaper R already removed `NAME`; A reads `NAME` while absent (`pid` empty), claimer B `ln`s a fresh lock, and A's `rm -f "$f"` deletes B's live claim, so C wins the same slot. Gating the `rm` on a non-empty dead pid closes it: only a `.reap` holder removes `NAME`, one at a time, and a lock only ever goes from dead-pid to absent to live, so a dead pid read under `.reap` is still the lock on disk at the `rm`.

- Decided: the reaper removes a lock only when it reads a non-empty, dead pid from it, because an absent read cannot tell "already reaped" from "claimed this instant", and the safe reading leaves the file alone.
- Decided: an empty lock file stays and the claimer moves to the next slot, because `ln` of a file already holding the pid never makes one, so an empty lock comes only from outside tampering, and removing it safely needs the same read-then-remove that caused this bug. This drops "(or a lock with no pid)" from the comment above the reap.
- Decided: the s13 check belongs in `test-work-parallel-plan.sh`, because that script runs s13 (`run_groups ... "plan s13 s14"`); `test-work-parallel.sh` does not.

## References

docs/tasks/review/961-runs-at-once-on-one-machine-never-share-a-sprintbi.md
docs/sprintbias/lib.sh
docs/tests/lib-work-parallel.sh

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/lib-work-parallel.sh
**Uses:** docs/tests/test-work-parallel-plan.sh
**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps; lib.sh ships via release.sh)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (concurrency: claimers racing one lock); `docs/project.md` → ## Known edges (Bash 3.2: run touched scripts under `/bin/bash`)
**Terms:**
- None.
**Conflicts:**
- The task named `test-work-parallel.sh` as its Tests, but s13 runs in `test-work-parallel-plan.sh` → Tests and Done when name `test-work-parallel-plan.sh`.
- The comment above the reap in `_sprintbias_slot_take` says a lock "with no pid" is reaped → the fix leaves an empty lock in place and updates the comment.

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

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `_sprintbias_slot_take` (`docs/sprintbias/lib.sh` ~2643): the `.reap` branch runs `{ [ -n "$pid" ] && kill -0 "$pid"; } || rm -f "$f"`, so an empty read (lock absent) still removes `NAME`: the race is in the code.
- `sprintbias_slot_release` removes only a lock holding its own pid; it is not part of the race.
- s13's breaker (`docs/tests/lib-work-parallel.sh` ~901-915) already uses the fifo from #972 and runs 12 claimers over dead locks on default, 1, 2, 3.

### Remaining work
- In `_sprintbias_slot_take`, remove `NAME` under `NAME.reap` only when the re-read pid is non-empty and dead; update the comment.
- Add the s13 case: an empty `default` lock stays, and `sprintbias_slot_claim default` gets slot 1.
- Run the breaker loop 20 times, then `bash docs/tests/test-work-parallel-plan.sh`, both under `/bin/bash` as well.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `_sprintbias_slot_take` now removes a slot lock only when the `NAME.reap` holder reads a non-empty, dead pid from it, so an absent or empty lock (possibly a claim linked in that instant) stays, and s13 guards the empty-lock case.

Checks run: the s13 breaker loop 20 times (20 PASS lines); `bash docs/tests/test-work-parallel-plan.sh` and the same under `/bin/bash` (150 passed, 0 failed each); s13 under `/bin/bash`.

### Files changed
docs/sprintbias/lib.sh
docs/tests/lib-work-parallel.sh
CHANGELOG.md

### Decided
- Decided: a dead holder D's lock is removed only by the holder of `NAME.reap.D`, and only when it reads D (still dead) from the lock again; a reap lock whose holder R died stays and the next reaper takes `NAME.reap.D.R`, because clearing a dead reaper's lock is itself a read-then-remove that let two reapers each remove a fresh claim, and an absent or empty read cannot tell "already reaped" from "claimed this instant". (Breaker re-decided: was one `NAME.reap` per slot, cleared by the next claimer when its holder died; with dead reap locks left by a crash, 21 of 30 rounds of 12 claimers shared a slot.)
- Decided: an empty lock file stays and the claimer moves to the next slot, because `ln` never makes an empty lock, so one comes only from outside tampering; the comment above the reap now says so.
- Decided: the reap re-read uses `read -r pid < "$f"` like the first read, in place of `pid="$(cat ...)"`, because one read form covers absent and empty the same way and saves a subshell.
- Decided: the s13 check lives in `test-work-parallel-plan.sh`, because that script runs s13.

### Edges found
- Concurrency: before this change the breaker already passed 8 of 8 runs here (the absent case was gated by `cat`'s exit status), but an empty lock was still removed under `.reap`; the new s13 case "a lock with no pid stays and the claimer moves on to the next slot" guards that path.

### Assumptions
None.

### Doc follow-ups
- #961's first Decided line still says a `.reap` lock whose holder died "is cleared on the next pass"; since #973 it stays and the next reaper takes `NAME.reap.D.R`.

### Edges found (breaker)
- Again and after: claimers starting together after a crash that also killed a claimer mid-reap (dead `NAME.reap` locks beside dead slot locks) shared a slot in 21 of 30 rounds (12 claimers): two claimers each cleared the dead reap lock, a fresh reaper's lock went with it, and two reapers each removed a fresh claim. Fixed in `_sprintbias_slot_take` (reap lock named for the dead pid; a dead reaper's lock stays); s13's breaker now puts dead reap locks on `default` and 1, and fails 1 in 6 runs on the old code.

### Rules checked
- A check fails when the behavior it proves breaks — pass (docs/tests/lib-work-parallel.sh:906: the breaker fails on the old clear-the-dead-reap-lock code)
- Each test case names the failure it guards — pass (docs/tests/lib-work-parallel.sh:901, :906)
- A test sets up its own data, no env or clock — pass (docs/tests/lib-work-parallel.sh:910: its own lock folder, fifo release, no sleep)
- Scratch and probes in docs/tmp/scratch — pass (docs/tmp/scratch/break-973/stress.sh)
- Bash 3.2: touched scripts run under /bin/bash — pass (docs/sprintbias/lib.sh:2653; `/bin/bash docs/tests/test-work-parallel-plan.sh` 150 passed)
- lib.sh comment blocks are 1-3 line contracts (test-policy.sh) — fail, fixed (docs/sprintbias/lib.sh:2650: the 4-line reap comment, then 3 lines)
- Each Decided line holds up — fail, fixed (the reap Decided line, re-decided above)

**Breaker**: 11 cases tried · 2 fixed · 0 filed · $1.39

**Proof**: 2026-12-14 · bash docs/tests/test-work-parallel-plan.sh · pass

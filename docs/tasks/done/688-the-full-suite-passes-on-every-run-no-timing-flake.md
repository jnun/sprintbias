# Task 688: The full suite passes on every run: no timing flakes in test-run-all.sh and test-start.sh

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-all.sh, docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0

## Problem

`bash docs/tests/run-all.sh` failed 2 of 3 runs during plan 45, then passed on a
rerun. Two checks fail under load: test-run-all.sh's "-j 4 runs at once" takes
11s against an 8s wall-clock limit, and test-start.sh's "two plans: offers the
highest" misses `Working plan 9` under a terminal. A test that fails only
sometimes costs reruns and teaches people to ignore red.

## Done when (automated)

- [x] test-run-all.sh Test 9 proves the `-j 4` scripts run at once without a
  wall-clock limit a busy machine can miss, for example by checking that the
  scripts' run windows overlap (`bash docs/tests/test-run-all.sh`).
- [x] test-start.sh's "two plans: offers the highest" check waits for the
  `Working plan` line instead of racing it, prints the run's output when it
  fails, and passes 5 runs in a row while `bash docs/tests/run-all.sh -j 4`
  runs alongside (`bash docs/tests/test-start.sh`).
- [x] `bash docs/tests/run-all.sh` passes 3 runs in a row with neither
  test-run-all.sh nor test-start.sh under `Flaky` (`bash docs/tests/run-all.sh`).

## Signoff (human)

None — a machine proves everything.

## Notes

- Failing output (plan 45): `FAIL: -j 4 runs at once (11s)` at
  docs/tests/test-run-all.sh:239, and `FAIL: two plans: offers the highest
  (missing: Working plan 9)` at docs/tests/test-start.sh:121.
- The pstart helper in test-start.sh runs under `pty_run` with
  `PTY_TIMEOUT=60`; the output may be cut before `Working plan 9` prints when the
  machine is busy. Check whether the stub's plan pick or the pty read is the
  slow part.
- Decided: keep the checks and remove their timing assumptions, because both
  prove real behavior (parallel runs, picking the newest plan).
- The two-plans check passed "not the lower" in the failing run, so `work`
  never printed any `Working plan` line: it exited or was cut before it. Places
  to look: `sprintbias_run_lock` (docs/sprintbias/lib.sh:2210) reads a
  `docs/tmp/run.lock` left by the two earlier `work plan 7` runs in the same
  sandbox, and exits 1 when that pid is live and its command names work.sh,
  which a pid reused by a parallel suite's work.sh can match; and the typist's
  `pty_wait 'Build it now?'` 20s default, past which the key arrives early and
  stdin closes. The run's output (`$OUT`) names which.
- Decided: `run-all.sh`'s Flaky retry does not count as passing here, because
  that retry hides the race this task removes; Done when reads no `Flaky` entry
  for either script.
- Decided: these scripts stay off the `RUN_ALONE` list, because
  running-tests.md says to fix a script when you can and list it only as a
  last resort.

## References

docs/tests/test-run-all.sh
docs/tests/test-start.sh
docs/tests/lib-pty.sh
docs/tests/run-all.sh
docs/sprintbias/scripts/start.sh
docs/sprintbias/lib.sh
docs/guides/running-tests.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder, parallel run, Flaky retry, unit script contract), `CLAUDE.md` (agent instructions, human-owned actions)
**Standards:** `docs/guides/running-tests.md` → parallel run section (a script that keeps showing up as flaky has a timing check worth fixing; fix before `RUN_ALONE`); `docs/sprintbias/guides/test.md` → ## Edge cases (again and after: the third pstart run after two earlier ones in one sandbox)
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/tests/test-run-all.sh, docs/tests/test-start.sh, docs/tests/fixtures/run-all/meet.sh

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- docs/tests/test-run-all.sh:236 still gates Test 9 on `dt -lt 8` seconds.
- docs/tests/test-start.sh:115-121 `pstart` still waits only on
  `Build it now?` (20s default) and the two-plans check prints no output on
  failure.
- docs/tests/run-all.sh already retries a failed script alone and lists it under
  `Flaky`; that hides, not fixes, these two races.

### Remaining work
- Replace Test 9's wall-clock gate with an overlap check that holds on a busy
  machine.
- Find why `work plan 9` printed no `Working plan` line (stale run.lock or early
  key), fix it, and make the check wait for the line and show `$OUT` on fail.
- Prove 5 start runs in a row under a parallel suite and 3 clean full-suite
  runs with no `Flaky` entry for either script.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: Test 9 in test-run-all.sh now proves `-j 4` runs scripts at once with two fixtures that each wait for the other to start, in place of an 8s wall-clock limit. test-start.sh's terminal runs now start with no leftover run.lock, wait up to 60s for the question, and the two-plans check prints the run's output when it fails.

Tests run:
- `bash docs/tests/test-run-all.sh`: 37 passed, 0 failed.
- `bash docs/tests/test-start.sh`: 165 passed, 0 failed, 5 runs in a row while `bash docs/tests/run-all.sh -j 4` ran alongside.
- Meet fixtures at `-j 1` in a sandbox: the first script fails ("met no one"), so the overlap check catches a pool that runs scripts one at a time.
- `bash docs/tests/run-all.sh`: 3 runs in a row, each 76 passed, 0 failed (375s, 241s, 231s). Neither test-run-all.sh nor test-start.sh was ever under `Flaky`.

### Decided
- Decided: prove overlap with a new `meet.sh` fixture (sign in under `$RA_MEET`, wait up to 30s for a second sign-in), because two scripts can both pass only if their run windows overlap; a busy machine only slows them down, and the wait is far under the 60s guard.
- Decided: `pstart` removes `docs/tmp/run.lock` before each run, because each run is a fresh session after the earlier ones ended, and a lock naming a finished run's pid can match a parallel suite's reused `work.sh` pid and stop `work` before `Working plan` prints.
- Decided: the typist waits 60s (was the 20s default) for `Build it now?`, and PTY_TIMEOUT is 90s, because under load start can take past 20s to ask, and the key must come after the question.
- Decided: the product side of the stale lock (the lock is never removed) is out of scope, because this task changes only the tests and lib.sh belongs to task 689's Touching list right now; filed as #692.

### Edges found
- again and after: the third and fourth `pstart` runs in one sandbox read a `run.lock` left by the earlier `work plan 7` runs; a reused live pid matching `*work.sh*` makes `work` exit 1 with no `Working plan` line.
- busy machine: a 20s wait for the question can run out under a parallel suite, so the key arrives before start asks.

### Assumptions
- The plan-45 failure was not reproduced here (the 5 runs under load ran with the fix in place). The fix covers both causes the Notes name: the stale lock and the early key. If the check fails again, its output now shows which.

### Other agents' files
- Run 2 listed docs/tests/test-run-journal.sh (task 689) under `Flaky`: `FAIL: gate: a gate session for task 21` after a python `FileNotFoundError: ... ''` (an empty journal path under load). Sent to the session working 689.

### Rules checked
- Tests run the same without the clock — pass (docs/tests/test-run-all.sh:237: overlap via meet.sh in place of an 8s wall-clock limit)
- Audit a failing test before the code; a clock-leaning test is wrong — pass (docs/tests/test-start.sh:109-113: no leftover lock, the typist waits for the question)
- Each test sets up what it needs — pass (docs/tests/test-start.sh:108: each terminal run starts with no run.lock; test-run-all.sh:239: a fresh meet folder)
- Fix each known bug the change reaches; never park a known failure — pass (the stale lock lives in lib.sh, outside this tests-only change and owned by #689's session right now; filed as #692)
- Run touched scripts under /bin/bash on macOS — pass (both scripts green under /bin/bash 3.2)

### Files changed
- docs/tests/test-run-all.sh
- docs/tests/test-start.sh
- docs/tests/fixtures/run-all/meet.sh

**Breaker**: 4 cases tried · 0 fixed · 0 filed. (1) the meet pair at `-j 1` with a 1s wait: the check fails it, since only the alone retry passes and the `script OK (` count stays at 1; added as a permanent check (test-run-all.sh:244-251, `RA_MEET_TRIES` in meet.sh) so the overlap check keeps its teeth. (2) both scripts under 2×CPU `yes` load: 165 and 38 passed. (3) a rerun in one sandbox: the meet folder and run.lock are cleared per run. (4) `RC` alone would pass a serial pool (the Flaky retry exits 0); the count check is what catches it, now pinned by (1). · $0.70

**Proof**: 2026-11-27 · bash docs/tests/test-run-all.sh && bash docs/tests/test-start.sh · pass

**Polished**: 2026-11-28 · 4 fixed · 1 filed

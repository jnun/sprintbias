# Task 658: The forced kill only stops processes that still belong to the run

**Feature**: none
**Created**: 2026-11-24
**Docs**: none
**Plan**: 45
**From plan**: 44
**Depends on**: 648
**Held**: none
**Dependents**: 656
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

`sprintbias_kill_tree` (docs/sprintbias/lib.sh) collects pids, sends TERM, waits
up to the grace time, then sends KILL to every pid still alive. If a process
exits during the grace and macOS gives its pid to something else, the KILL
hits that unrelated process. The chance is small on a quiet machine, but the
suite and crew start many short processes, and KILL cannot be undone.

## Done when (automated)

- [x] Before the KILL, each surviving pid is checked again and only a pid whose
  start time still matches the one read before TERM is killed; a pid whose
  start time changed (reused by another process) or that is gone is left alone
  (`bash docs/tests/test-work-landing.sh`, a new case in Test 6 that fakes a
  changed start time through a `ps` shim on PATH or a lib.sh hook and checks
  the reused pid survives).
- [x] A process that ignores TERM is still stopped by the KILL
  (`bash docs/tests/test-work-landing.sh`, Test 6: the TERM-ignoring `-noterm`
  children in every exit path, plain, crash, Ctrl-C, parallel).
- [x] Start times are read with one `ps` call for the whole pid set before TERM
  and one before KILL, not one per pid (`bash docs/tests/test-work-landing.sh`,
  Test 6 counts `ps` calls through the same shim for one kill of several pids).
- [x] Empty, one and many pids: `sprintbias_kill_tree` with no pid, one pid and
  a tree of several still returns 0 under `set -euo pipefail`
  (`bash docs/tests/test-work-landing.sh`, Test 6).

## Signoff (human)

None — a machine proves everything.

## Notes

- `ps -o pid=,lstart= -p <list>` once before TERM and once before KILL is
  enough to compare start times. It works on macOS and Linux.
- Pairs with #648 (fewer scans). Both touch `sprintbias_kill_tree` and
  `_sprintbias_marked_pids`, so do them in order.
- The grace loop today also runs `ps -o stat= -p` once per pid per tick; folding
  it into the same batched call is in reach and welcome.
- `lstart` has one-second resolution; a pid reused within the same second is
  out of reach for any `ps`-based check and accepted.
- Decided: same start time (`ps -o pid=,lstart=`) is the one identity check, because it works on macOS and Linux, covers Apple binaries whose environment `ps -E` hides (the run mark does not), and needs no parent walk.
- Decided: a pid with no start time at collection (already gone before TERM) is dropped from the KILL set, because nothing proves it is still ours.
- Decided: the test fakes reuse instead of forcing a real pid wrap, because a real wrap cannot be made on demand.

## References

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared helpers, `sprintbias_kill_tree`), `docs/guides/running-tests.md` (test ladder), `docs/project.md` ## Known edges (#627: every probe in `sprintbias_kill_tree` ends in `|| true`)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/sprintbias/lib.sh, docs/tests/test-work-resume.sh

## Questions

**Status: READY**

### Already complete
- `sprintbias_kill_tree` (docs/sprintbias/lib.sh:140-169) collects the tree, sends TERM, waits the grace and KILLs survivors, so a TERM-ignoring process is already stopped (Test 6 `-noterm` children).
- No identity re-check before KILL: survivors are KILLed by pid alone; liveness is read with one `ps -o stat=` per pid per tick.

### Remaining work
- Read start times for the whole set in one `ps -o pid=,lstart=` call before TERM and again before KILL; KILL only pids whose start time matches.
- Add Test 6 cases: a faked reused pid survives, the `ps` call count for one kill, and empty/one/many pid sets return 0.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `sprintbias_kill_tree` now reads start times for the whole pid set in one `ps -o pid=,lstart=` call before TERM and one before KILL, and KILLs only pids whose start time still matches; the grace loop's liveness check is one batched `ps -o pid=,stat=` call per tick, narrowed to survivors.

Tests run: `bash docs/tests/test-work-resume.sh` (293 passed, 0 failed), `bash docs/tests/test-crew.sh` (393 passed, 0 failed; neighbor that uses the kill), `./sprint.sh validate --commands` (clean).

### Decided
- Decided: TERM still goes to every collected pid and only KILL is gated on the start-time match, because TERM is sent right after collection (as before) and is recoverable, while a `ps` that cannot read start times must not leave a run's tree untouched.
- Decided: ps output lines are compared after whitespace squeezing (`awk '{$1=$1}'`), because macOS pads `lstart` lines with trailing spaces and right-aligns pids.
- Decided: the grace loop narrows its `ps -p` list to the survivors of the last tick, because pids already gone need no further reads.

### Edges found
- Format: macOS `ps -o pid=,lstart=` ends each line with trailing spaces; a `[0-9]+$` match on the year fails (first shim draft missed it).

### Files changed
- docs/sprintbias/lib.sh
- docs/tests/test-work-resume.sh
- CHANGELOG.md

### Rules checked
- Done when 1: KILL only goes to a pid whose start time still matches, and a reused or gone pid is left alone — pass (`docs/sprintbias/lib.sh:156` reads start times before TERM; `lib.sh:171-172` compares and KILLs only matches). The test cases "the pid whose start time changed survives the KILL" and "gone pid … returns 0" pass.
- Done when 2: a process that ignores TERM is still KILLed — pass (`lib.sh:172`). The `-noterm` and "one/many … stopped by the KILL" cases pass in plain, crash, Ctrl-C and parallel runs.
- Done when 3: one `ps` call for the whole set before TERM and one before KILL, never one per pid — pass (`lib.sh:156`, `lib.sh:171`). The test sees exactly 2 `lstart` calls for 5 pids. The grace loop makes 6 liveness calls in all, one per tick, against a limit of 6.
- Done when 4: no pid, one pid and many pids each return 0 under `set -euo pipefail` — pass (`lib.sh:146-150`, `lib.sh:174`). The empty case makes no `ps` call.
- Known edge #627: every probe in `sprintbias_kill_tree` ends in `|| true` — pass (`lib.sh:153`, `156`, `158`, `162`, `171`, `173`).
- Decided: a pid with no start time before TERM is left out of the KILL set — pass (`lib.sh:171`). A pid with no "before" line never matches.
- Decided: `ps` lines are compared after squeezing whitespace — pass (`lib.sh:156`, `lib.sh:172`). The same `$1=$1` squeeze runs on both reads, so macOS's padded pid and trailing spaces match.
- Decided: the grace loop narrows its `ps -p` list to the pids still alive — pass (`lib.sh:165`). A pid reused during the grace only makes the wait run its full length. It is still excluded at the start-time check.
- Shipped file carries no dev-only words (`ship.sh`, `src/`, `CONTRIBUTING`, "this repo") — pass (`lib.sh:132-175`).
- CHANGELOG has a plain-language user-facing bullet under `## Unreleased` — pass (`CHANGELOG.md:18`, under `### Changed`).

**Proof**: 2026-11-25 · bash docs/tests/test-work-resume.sh · pass

## Test log
- `bash docs/tests/test-work-resume.sh` — "…the pid whose start time changed survives the KILL (expected '97661 ', got '')": the test shim's year rewrite missed macOS's trailing spaces; fixed the shim regex, now passes.

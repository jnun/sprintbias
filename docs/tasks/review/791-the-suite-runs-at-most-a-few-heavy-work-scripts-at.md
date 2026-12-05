# Task 791: The suite runs at most a few heavy work scripts at once

**Feature**: none
**Created**: 2026-12-04
**Plan**: 54
**From plan**: 53
**Depends on**: none
**Dependents**: 793
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

`run-all.sh` starts as many scripts as the machine has cores, slowest first. The slowest scripts are the ones that drive `work.sh` with real sleeps and many process starts (landing, pipeline, resume, parallel, human-test, chat, proof). Started together, they run 2.5 to 5.5 times slower than alone: `test-work-resume.sh` takes 75 s alone and passed the 400 s cap in the suite. The full suite is what gates plan close and release, so it must pass on a healthy tree every time, on any machine.

## Done when (automated)

- [x] run-all runs at most a set number of heavy scripts at once (default 3, `RUN_ALL_HEAVY_JOBS`); light scripts fill the remaining slots. `bash docs/tests/test-run-all.sh`
- [x] The heavy list lives in run-all.sh beside `RUN_ALONE`, one script per line with its reason, and every entry names a script that exists and carries a reason. `bash docs/tests/test-run-all.sh`
- [x] With stub scripts marked heavy, no more than `RUN_ALL_HEAVY_JOBS` of them run at the same time, and light stubs run beside them. `bash docs/tests/test-run-all.sh`
- [x] A heavy script that waits for a heavy slot does not hold back the light scripts queued after it. `bash docs/tests/test-run-all.sh`
- [x] `RUN_ALL_HEAVY_JOBS` that is not a whole number above 0 exits 2 with the usage line, as a bad `-j` does. `bash docs/tests/test-run-all.sh`
- [x] docs/guides/running-tests.md and run-all.sh's header describe the heavy limit and its setting. `bash docs/tests/test-run-all.sh`

## Signoff (human)

None — the suite proves every outcome.

## Notes

- Measured 2026-12-04: `_rank_tasks` on a 24-task chain takes 0.6 s alone and 2.0 s with 10 copies at once; `test-work-parallel.sh` takes 45 s alone and 110–208 s under suite load.
- Decided: limit concurrent heavy scripts rather than raise the 400 s cap, because the cap catches real hangs and a raised cap only hides the slowdown.

- Decided: the two-full-runs proof lives in #793, the plan's last task, because a task's worker leaves the full suite to plan close.
- Decided: the heavy list starts with the seven scripts named in Problem plus `test-dep-work.sh` (flaky in bug 17) and `test-work-cost.sh` (350 s in the last loaded run), because each drives work.sh with real sleeps; each line's reason says so.
- Decided: the test marks stubs heavy by editing its sandbox copy of run-all.sh, as Test 12 does for `RUN_ALONE`, and proves the cap with an overlap counter in a new fixture (each heavy stub records how many heavy stubs run beside it), because that keeps the real list free of test-only entries.
- Decided: the launch loop skips a heavy script while the heavy slots are full and launches the next light one in start order, because breaking out of the loop would idle free slots behind a waiting heavy script.
- Decided: the heavy limit never raises the job count; with `-j 1` everything still runs one at a time, and run-alone scripts keep running alone after the batch, because the three limits nest.
- Consequence: maintainers can set `RUN_ALL_HEAVY_JOBS` to change how many heavy scripts run at once, was none, because the safe count depends on the machine.

## References

docs/tests/run-all.sh (`RUN_ALONE`, the launch loop, `TIMES_FILE` ordering)
docs/guides/running-tests.md
docs/tests/test-run-all.sh (Test 9 meet pair, Test 12 run-alone list)
docs/tests/fixtures/run-all/meet.sh

## Grounding

**Touching:** docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/tests/fixtures/run-all/heavy.sh, docs/tests/fixtures/run-all/light.sh, docs/guides/running-tests.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/fixtures/run-all/
**Sources:** `docs/guides/running-tests.md` (test ladder, run-all job slots and the run-alone list)
**Standards:** `docs/guides/running-tests.md` → the `RUN_ALONE` paragraph (a one-line reason per listed script; fix a script rather than list it) and the unit-script contract for the new test cases; `run-all.sh` → the `-j` validation (`bad_jobs`, exit 2) for the new setting.
**Terms:**
- None.
**Conflicts:**
- running-tests.md says the slowest scripts start first; with the heavy limit a slow heavy script waits for a heavy slot while lighter ones start → the work updates that paragraph to say heavy scripts start slowest first within their limit.
- Task 790 also edits run-all.sh (`print_block`) → the two run in sequence through Touching; this task leaves `print_block` as it is.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- run-all.sh has one pool limit (`jobs`, from `-j`/`RUN_ALL_JOBS`/CPU count), the `RUN_ALONE` list, and slowest-first start order from `docs/tmp/run-all-times`; no heavy class or second limit exists.
- test-run-all.sh covers the pool (Test 9 meet pair) and the run-alone list (Test 12), with no heavy cases.
- running-tests.md describes `-j`, `RUN_ALONE` and slowest-first order, with no heavy limit.

### Remaining work
- Add a `RUN_ALL_HEAVY` list beside `RUN_ALONE` (name, then reason) and `RUN_ALL_HEAVY_JOBS` (default 3, validated like `-j`).
- In the launch loop, count running heavy scripts; skip a heavy one while the heavy slots are full and launch the next light one.
- Add a heavy overlap fixture and test cases: cap held, light stubs run beside, a waiting heavy does not block light ones, bad values exit 2, every list entry is real with a reason.
- Update run-all.sh's header and running-tests.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: run-all.sh now runs at most `RUN_ALL_HEAVY_JOBS` (default 3) scripts from its new `RUN_ALL_HEAVY` list at once, and light scripts fill the free slots even behind a waiting heavy one.

Tests run: `bash docs/tests/test-run-all.sh` (92 passed, 0 failed). Mutation checks: launching with `break` in place of the skip fails the light-start case (`LIGHT_START running=1 done=4`); removing the heavy check fails the overlap case.

New tests (test-run-all.sh Test 17) guard:
- the cap: five heavy stubs at `-j 7`, `RUN_ALL_HEAVY_JOBS=2`, never more than 2 at once, and 2 side by side (an overlap counter in fixtures/run-all/heavy.sh);
- skip, not stop: light stubs queued after waiting heavy ones start before any heavy stub finishes (fixtures/run-all/light.sh);
- nesting: `-j 1` with `RUN_ALL_HEAVY_JOBS=5` still runs one at a time;
- bad values `0`, `x`, empty, `-1`, `03` exit 2 with the usage line;
- every `RUN_ALL_HEAVY` entry names a real script with a reason;
- `--help` and running-tests.md describe the limit and its setting.

### Decided
- Decided: fixed run-all holds RUN_ALL_HEAVY_JOBS and -j above 9999 at 9999, because a count past the shell's integer range broke [ -lt ] and the launch loop spun forever (the suite hung)
- Consequence: maintainers can set `RUN_ALL_HEAVY_JOBS` to change how many heavy scripts run at once, was none, because the safe count depends on the machine.
- Decided: the suite header line shows `heavy=N` before `jobs=N`, because existing checks read the job count at the line's end.
- Decided: a set-but-empty `RUN_ALL_HEAVY_JOBS` is refused like `-j` with nothing, and a leading zero is refused as `-j 03` is, because the two settings share one rule.
- Decided: run-all holds `RUN_ALL_HEAVY_JOBS` and `-j` above 9999 at 9999, because a count past the shell's integer range broke `[ -lt ]` and the launch loop spun forever (test-run-all.sh Test 17, "a huge count").
- Decided: light.sh is a second new fixture beside heavy.sh, because a light stub that reports what heavy stubs were doing at its start is the direct proof of skip-not-stop.

### Edges found
- ordering: a waiting heavy script ahead of light ones in start order (covered by the skip).
- nesting: heavy limit above the job count (covered by `-j 1`).
- extremes: a count past the shell's integer range (held at 9999).

### Files changed
- docs/tests/run-all.sh
- docs/tests/test-run-all.sh
- docs/tests/fixtures/run-all/heavy.sh
- docs/tests/fixtures/run-all/light.sh
- docs/guides/running-tests.md

**Proof**: 2026-12-04 · bash docs/tests/test-run-all.sh · pass

**Breaker**: 9 cases tried · polish

**Polished**: 2026-12-05 · 7 fixed · 0 filed

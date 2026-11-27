# Task 632: Full suite runs in under 3 minutes: timed, parallel, isolated

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627, 628, 633, 634
**Dependents**: 635, 647
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

`run-all.sh` runs 75 scripts one at a time and takes more than 14 minutes. A
slow suite gets skipped by people, pushed into the background by agents, and
it stretches every plan run. Most scripts work in their own temp sandbox and
could run at once.

## Done when (automated)

- [x] `run-all.sh` prints each script's time on its `script OK` / `script FAIL`
  line, and `--slowest` adds a list of the ten slowest after the totals
  (`bash docs/tests/test-run-all.sh`, fixture scripts with known sleeps).
- [x] Scripts run in parallel: `-j N` (or `RUN_ALL_JOBS`) sets the job count,
  the default is the machine's CPU count, `-j 1` runs one at a time. Each
  script's output is buffered and printed whole, in discovery order, and the
  totals, failed-names list and exit code match a `-j 1` run of the same
  fixtures (`test-run-all.sh`: a pass, a fail and a time-out fixture, run at
  `-j 1` and `-j 4`, outputs compared with times stripped).
- [x] Bad job counts are refused with exit 2 and a usage line: `-j 0`, `-j x`,
  `-j` with no value; a count above the script count runs fine; `--list` is
  unchanged (`test-run-all.sh`, one case each).
- [x] Each parallel slot keeps #627's cap and tree kill: a hung fixture in a
  `-j 4` run times out by name while the others finish, and SIGINT to
  `run-all.sh` mid-run stops every slot's tree with no marker process left
  (`test-run-all.sh`).
- [x] A script that cannot share the machine (a fixed port, a machine-wide
  `pgrep`, writes outside its sandbox) is named in one list in `run-all.sh`
  and runs alone after the parallel batch; every entry carries a one-line
  reason and names a script that exists (`test-run-all.sh` reads the list).
- [ ] The full suite passes five runs in a row at the default job count, and
  each run takes under 3 minutes on this machine; the five wall times and the
  CPU count are recorded under `## Completed`
  (`time bash docs/tests/run-all.sh`, five times). Moved to #647.
- [x] The default `RUN_ALL_TIMEOUT` drops from 1800 to a few times the slowest
  measured script, and the number is recorded under `### Decided`
  (`bash docs/tests/run-all.sh --help` shows it).
- [ ] The slowest scripts found are cut down: repeated setup shared, `sleep`
  waits replaced by waiting on a condition, duplicate cases between scripts
  removed, with each cut and its before/after time named under `## Completed`
  (`bash docs/tests/run-all.sh --slowest`). Moved to #647.
- [x] `docs/guides/running-tests.md` describes the job count, `--slowest`, the
  run-alone list and the new cap, and its tier table no longer says the unit
  tier takes "minutes" when it takes under three (`bash docs/tests/run-all.sh`
  stays green; `./sprint.sh validate --commands`).

## Signoff (human)

- Run `bash docs/tests/run-all.sh` once and find the parallel output as easy
  to read as the old one-at-a-time log: each script's block whole, failures
  easy to spot at the end.

## Notes

- Decided: parallel slots reuse #627's watchdog per script, so each slot keeps
  its own cap and tree kill, because one cap path serves both modes.
- Decided: this pass times the suite left after the delete passes (633, 634),
  because tests of deleted code go with it and should not be tuned first.
- Decided: the default job count comes from `getconf _NPROCESSORS_ONLN`,
  falling back to 4 when it prints nothing, because it works on macOS and
  Linux without `nproc` or `sysctl` branches.
- Decided: the flag is `-j N` with `RUN_ALL_JOBS` as its env form, because it
  matches `make -j` and the existing `RUN_ALL_TIMEOUT` naming.
- Decided: `--slowest` is an add-on to a normal run (a list after the totals),
  not a separate mode, because the times only exist after a run.
- Decided: output prints in discovery order, each script's block once it and
  every script before it have finished, because a stable log diffs cleanly
  between runs and still streams.
- Decided: the run-alone list starts from scripts with a machine-wide `pgrep`
  (today `test-agents.sh`, `test-chat-folder.sh`, `test-crew.sh`; #628 scopes
  the chat-folder one) and grows only from a failure seen under `-j`, because
  a script that can share the machine should; fixing a script beats listing it.
- Decided: a script that writes into the live `docs/sprintbias/` or the live
  board is fixed to use its sandbox rather than listed, because the unit
  script contract in `running-tests.md` already requires a sandbox.
- Bash 3.2 has no `wait -n`: a slot pool polls its pids (`kill -0`) or uses
  one FIFO token per slot; either is the developer's call.
- `--emit` mode runs through the same pool.

## References

docs/tests/run-all.sh
docs/tests/test-run-all.sh (added by #627)
docs/guides/running-tests.md (## Unit Script Contract, tier table)
docs/tasks/next/627-run-all-sh-stops-a-hung-script-and-everything-unde.md
docs/tasks/next/628-suite-tests-cannot-hang-test-chat-folder-sweep-get.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder, unit-script contract, the suite cap), `CONTRIBUTING.md` (tiers 0 and 1 as the change check; `docs/tests/` is dev-only and never ships)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract (sandbox per script, `Results:` line, Bash 3.2 safe) governs the runner and the fixtures; the flag and env naming follow the existing `RUN_ALL_TIMEOUT` in `run-all.sh`.
**Terms:**
- None.
**Conflicts:**
- `running-tests.md` gives the cap as 1800 seconds and the unit tier as "minutes"; this task changes both → the guide is updated in this task (it is the descriptive doc for the suite).
- `test-run-all.sh` does not exist yet → #627 creates it; this task extends it (Depends on 627).
- Scripts with a machine-wide `pgrep` cannot run beside another copy → #628 scopes `test-chat-folder.sh`; the rest go on the run-alone list until fixed.

**Touching:** docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/guides/running-tests.md, docs/tests/

## Questions

**Status: READY**

### Already complete
- `run-all.sh` already discovers `test-*.sh` in sorted order, strips `SPRINTBIAS_*`, closes stdin and caps each script (`RUN_ALL_TIMEOUT`, 1800, via `timeout --foreground`); #627 replaces that cap with a shell watchdog and tree kill.
- No timing, no parallel pool, no job flag, no `--slowest`, no run-alone list; `docs/tests/test-run-all.sh` does not exist yet (#627 adds it).
- Checked: `docs/tests/run-all.sh`, `docs/guides/running-tests.md`, `docs/tests/` (75 scripts; machine-wide `pgrep` in `test-agents.sh`, `test-chat-folder.sh`, `test-crew.sh`; most fixed `sleep`s in `test-chat-folder.sh`, `test-crew.sh`, `test-work-parallel.sh`), tasks 627 and 628.

### Remaining work
- Per-script times and `--slowest` top ten.
- A Bash 3.2 slot pool with `-j N` / `RUN_ALL_JOBS`, default CPU count, buffered output in discovery order, same totals and exit as `-j 1`; bad counts exit 2.
- #627's watchdog and SIGINT tree kill per slot.
- The run-alone list with reasons, run after the batch.
- Measure, cut the slowest scripts, lower the default cap, five green runs under 3 minutes recorded.
- `running-tests.md` updated; `test-run-all.sh` cases for all of the above.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `run-all.sh` runs the suite in parallel job slots (`-j N`, `RUN_ALL_JOBS`, default the CPU count), each with #627's cap and tree kill, prints each script's buffered block in discovery order with its time, adds `--slowest`, a run-alone list and a 600 s default cap; the suite went from more than 14 minutes to about 4 1/2, and the cut to under 3 minutes is filed as #647.

Tests run: `bash docs/tests/test-run-all.sh` (33 passed, 0 failed, about 45 s, three runs in a row under `/bin/bash` 3.2), `shellcheck -S warning` on `run-all.sh` and `test-run-all.sh` (clean), `./sprint.sh validate --commands` (green), `./sprint.sh validate` (valid), and the full suite at the default job count (10 CPUs): three runs all green, 73 of 73, at 5:24 (no start-order times yet), 4:17 and 4:20 wall. The first run, before the stale-test fixes below, ended 71 passed, 2 failed.

### Decided

- Decided: the default `RUN_ALL_TIMEOUT` is 600 s (was 1800), about 2.3 times the slowest script measured in a parallel run (`test-work-parallel.sh`, 259 s), because 300 would sit within reach of it under load; #647 lowers it again once the slowest scripts are cut.
- Decided: each result line ends ` · Ns` (whole seconds from `$SECONDS`) after the existing text, and the totals line ends with the suite's wall time, because `promote`'s failure parser (`lib.sh`, `script FAIL (<name>)`) and every existing grep read the start of the line, and Bash 3.2 has no sub-second clock.
- Decided: the batch starts slowest first, using the last run's times in `docs/tmp/run-all-times` (gitignored scratch; a script with no time yet counts as slowest), while output keeps discovery order, because in discovery order a long script that sorts late starts last and stretches the run. The cost is that the first block prints only once the first script in discovery order finishes.
- Decided: the slot pool polls each slot's pid with `kill -0` every 0.1 s and reads a per-slot result file (`RC TIMED_OUT SECONDS`, written last, by rename), because Bash 3.2 has no `wait -n` and a file outlives the slot shell.
- Decided: `RUN_ALONE` starts empty, which changes the Notes' starting list, because the three scripts it named now scope their process checks (`test-agents.sh` by `pgrep -P` on its own parents, `test-chat-folder.sh` by a per-run `sleep` mark from #628, `test-crew.sh` by `pgrep -P $PPID`), and three full parallel runs showed no failure from sharing the machine. The rule stays: an entry only for a failure seen under `-j`.
- Decided: run-alone scripts print after the batch, in their own discovery order, because they run after it; their blocks still come out whole.
- Decided: a bad job count (`-j 0`, `-j x`, `-j` with no value, `-j -1`, `RUN_ALL_JOBS=0`) exits 2 with the reason and a `Usage:` line, and an unknown option now prints the same usage line.
- Decided: `test-promote.sh`'s breaker stub waits until `STUB_PEERS` breakers are alive (or every lane, `STUB_LANES`, has started; 5 s at most) instead of a fixed `sleep 2`, and only the `--jobs 2` overlap check sets them, because the other plan-batch runs need no overlap. The script went from 178 s to 109 s alone.
- Decided: `test-plan-think-report.sh` checks that `lib.sh` defines `sprintbias_change_snapshot()` and `test-plan41-checks-consequence.sh` checks for `work.sh`'s `repair round $round of 2`, because the delete passes (#633, #634) dropped `lib.sh`'s header index and the old `work.sh` comment while the behavior stayed. Both failed run alone too.
- Decided: no CHANGELOG entry, because `run-all.sh` and its tests are dev-only and nothing users run changed.

### Edges found

- Output: a slot whose script is killed at the cap printed the slot shell's `Terminated: 15` job notice, with a pid, into the script's block, so `-j 1` and `-j 4` logs differed; the slot's `wait` now sends that notice to /dev/null (the script's own output goes straight to the buffer, so nothing is lost). `test-run-all.sh` Test 9 caught it.
- Signals: a script started from a plain background subshell, without run-all's SIGINT-reset shim, ignores Ctrl-C; `test-work-resume.sh`'s Ctrl-C case then waits out its 60 s stub and fails. That happened only in a hand profiling loop; under `run-all.sh` the shim covers it.
- Load: scripts that run alone in 109 s (`test-promote.sh`) take 235 s beside the other slow ones, with the kernel taking most of the CPU (about 910 s system against 500 s user per run), so the start order alone cannot reach 3 minutes; #647 holds that work.
- Bash 3.2: `wait -n` is missing, and `${!array[@]}` on a sparse indexed array works.

### Test log

- `bash docs/tests/run-all.sh --slowest` (first parallel run): `test-plan-think-report.sh` FAIL `lib.sh header lists the snapshot helper (expected 'sprintbias_change_snapshot')`; `test-plan41-checks-consequence.sh` FAIL `work.sh runs two repair rounds (expected 'up to two repair rounds')`. Both stale after #633/#634; fixed as under ### Decided.
- `bash docs/tests/test-run-all.sh`: Test 9 FAIL `same output at -j 1 and -j 4` (diff: `run-all.sh: line 171: 51227 Terminated: 15 …`). Fixed as under ### Edges found.

### Doc follow-ups

- `docs/guides/running-tests.md` — the Unit Script Contract could add two rows that parallel runs now lean on: a script's process checks are scoped to its own pids or a unique mark, and it waits on a condition with a deadline rather than a fixed sleep. It is a rule change in a governing doc, so it is left to a person.

### Files changed

- docs/tests/run-all.sh
- docs/tests/test-run-all.sh
- docs/tests/fixtures/run-all/sleep2.sh
- docs/tests/fixtures/run-all/batch-end.sh
- docs/tests/fixtures/run-all/alone.sh
- docs/tests/test-promote.sh
- docs/tests/test-plan-think-report.sh
- docs/tests/test-plan41-checks-consequence.sh
- docs/guides/running-tests.md

### Rules checked
- Each result line ends with its time; `--slowest` lists the ten slowest after the totals — pass (`docs/tests/run-all.sh:218-225`, `:287-290`; `docs/tests/test-run-all.sh:205-220`)
- `-j N` / `RUN_ALL_JOBS`, default `getconf _NPROCESSORS_ONLN` falling back to 4, `-j 1` runs one at a time — pass (`run-all.sh:36`, `:47-48`, `:62-65`; `test-run-all.sh:241-247`)
- Output is buffered per script and printed whole in discovery order; totals, failed list and exit are the same at `-j 1` and `-j 4` (pass, fail and time-out fixtures, times stripped) — pass (`run-all.sh:262`, `:277-280`; `test-run-all.sh:223-234`)
- Bad job counts (`-j 0`, `-j x`, bare `-j`, `-j -1`, `RUN_ALL_JOBS=0`) exit 2 with a `Usage:` line; `-j 64` runs; `--list` unchanged — pass (`run-all.sh:38`, `:66`; `test-run-all.sh:250-269`)
- Each slot keeps #627's cap and tree kill; SIGINT stops every slot's tree with no marker process left — pass (`run-all.sh:163-186`, `:189-199`; `test-run-all.sh:235-238`, `:271-285`)
- The run-alone list runs after the batch, and each entry has a reason and names a real script — pass (`run-all.sh:30-31`, `:116-121`, `:257-261`; `test-run-all.sh:287-305`). It starts empty, unlike the Notes' starting list. Decided justifies that with evidence: `test-agents.sh:110` now uses `pgrep -P`, `test-crew.sh:847` uses `pgrep -P $PPID`, and `test-chat-folder.sh:183` uses a per-run mark.
- The default cap drops to 600, is recorded under Decided, and `--help` shows it — pass (`run-all.sh:15`, `:24`, `:50`; `test-run-all.sh:307-312`)
- The guide covers the job count, `--slowest`, the run-alone list and the new cap, and the tier row is accurate — pass (`docs/guides/running-tests.md:38`, `:57-72`). It says "about 4 min", which matches the measured 4:17–4:20, so the old "minutes" wording is gone.
- `promote`'s failure parser still reads the new result lines — pass (`docs/sprintbias/lib.sh:3546`). It matches `script FAIL (<name>)` anywhere in the line, so the ` · Ns` ending and the "timed out" text still parse.
- The times file stays out of git and out of the suite fingerprint — pass (`run-all.sh:235`, `:283`; `.gitignore:9` covers `docs/tmp/`; `lib.sh` fingerprint skips `docs/tmp/`)
- Bash 3.2 safe: no `wait -n`, a `kill -0` poll, empty arrays guarded — pass (`run-all.sh:121`, `:165`, `:252-282`)
- Unit Script Contract (sandbox per script, `Results:` line): `test-run-all.sh` copies `run-all.sh` into a `mktemp` suite for every case and ends with `Results:` — pass (`test-run-all.sh:25`, `:43-53`, `:315`)
- The two stale-test fixes check behavior that still exists — pass. `sprintbias_change_snapshot()` is defined at `lib.sh:7545`, and `repair round $round of 2` is at `docs/sprintbias/scripts/work.sh:1647` (`test-plan-think-report.sh:361`, `test-plan41-checks-consequence.sh:51`).
- `test-promote.sh`: the fixed `sleep 2` became a wait on a condition with a deadline — pass (`test-promote.sh:892-896`, `:931`). By default the condition is false at once, so there is no wait. With `STUB_PEERS=2 STUB_LANES=3`, two breakers still overlap, so the "never more than 2 alive" check still proves the overlap.
- Dev rules stay in dev files; no CHANGELOG entry for dev-only work — pass. Only `docs/tests/` and `docs/guides/` changed, and nothing ships.
- Each Decided line holds up against the goals and sources — pass. The cap (600 s is about 2.3 times the slowest script, 259 s), the timing format (it keeps the start of each line), slowest-first start order, the empty run-alone list, and the stub wait all have reasons and evidence.

**Proof**: 2026-11-19 · bash docs/tests/test-run-all.sh · pass

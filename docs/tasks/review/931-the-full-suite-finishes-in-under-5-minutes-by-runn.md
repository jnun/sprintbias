# Task 931: The full suite reports each script's CPU seconds and the machine's load

**Feature**: none
**Created**: 2026-12-13
**Plan**: 72
**From plan**: none
**Depends on**: 928
**Dependents**: 937
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-run-all-summary.sh, bash docs/tests/test-run-all-pool.sh, bash docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

Plan close and release wait on the full suite, and the suite is slow. All 11 scripts over 60 s (2026-12-13: `test-work-landing` 138 s, `test-work-resume` 132 s, `test-proof-command` 123 s, and the other `test-work-*` scripts) start a whole stubbed `work` run to check one behavior. Six tuning passes (#860, #878, #881, #882, #883 and the deleted #884) split scripts and cut waits, and none held, because elapsed time on a shared machine swings with load (a VM and Spotlight doubled it on 2026-12-11). Measure the suite by what a busy machine does not move: CPU seconds per script and the load at start, so #937 can pick which scripts to cut from real numbers.

## Done when (automated)

- [x] Goal (the full suite reports what each script costs): `run-all.sh` records each script's CPU seconds (user + system, children included) beside its elapsed seconds in `docs/tmp/run-all-times`, and the `slow:` warning reads CPU seconds against `RUN_ALL_BUDGET`. `bash docs/tests/test-run-all-summary.sh`
- [x] The summary prints the suite's elapsed time, total CPU seconds and the load average at start; a run started with load above the core count says its elapsed time does not count against the budget. `bash docs/tests/test-run-all-summary.sh`
- [x] A missing measure ends in a plain line and a normal run: where CPU time or the load average cannot be read, the summary prints `unknown` for it, skips only the warnings that need it, and keeps the exit code of the scripts; the test forces both by a stubbed reader. `bash docs/tests/test-run-all-summary.sh`
- [x] A `docs/tmp/run-all-times` in the old format (elapsed only), or none, still orders the run slowest first and is rewritten in the new format; the scheduler's ordering tests pass unchanged. `bash docs/tests/test-run-all-pool.sh`, `bash docs/tests/test-run-all-summary.sh`
- [x] The `--fail-fast` merge and every other `test-run-all.sh` check pass with the new file format. `bash docs/tests/test-run-all.sh`
- [x] `docs/guides/running-tests.md` (the budget paragraph under ## The Ladder) and the `run-all.sh` header (and its `--help`) say the budget reads CPU seconds and how the load note reads, on top of #928's wording there. `bash docs/tests/test-run-all-summary.sh`

## Signoff (human)

## Notes

- Decided: the baseline comes from the plan's test task, whose full-suite run writes the CPU seconds this task adds to `docs/tmp/run-all-times`, because a worker session cannot run the whole suite (#904).

- Decided: speed is judged by CPU seconds per script and by elapsed time only on a quiet machine, because a shared machine's load moves elapsed time and CPU time barely.
- Decided: this task measures; #937 cuts the slow scripts, because the CPU numbers pick which scripts to change, and one atomic task cannot rework 11 scripts (person's call, 2026-12-13).
- `RUN_ALL_TIMEOUT` (400 s) stays the one hard limit; it catches a hung script.
- Decided: CPU seconds come from the shell's `times` builtin in `run_slot` after `wait` (the second line: children's user + system, which counts every descendant the script reaps), because it is bash 3.2 safe, needs no `/usr/bin/time` and measures exactly the slot's tree.
- Decided: the load average reads `sysctl -n vm.loadavg` (macOS) or `/proc/loadavg` (Linux), the 1-minute figure, and the core count reads `getconf _NPROCESSORS_ONLN` apart from `-j`, because those are the stock readers on both platforms.
- Decided: the CPU and load readers are two named functions in `run-all.sh`, and the tests replace them in the sandbox copy the way `mark_heavy` edits the heavy list, because that forces `unknown` and a fixed CPU figure with no new public setting.
- Decided: `docs/tmp/run-all-times` lines become `ELAPSED NAME CPU`, because columns 1 and 2 keep their meaning, so the start order and the `--fail-fast` merge read an old two-column file unchanged; a missing CPU column reads as unknown.
- Decided: the per-script result line reads `script OK (name) · 12s · 8s CPU`, the slow line `slow: <script> <N>s CPU (budget <B>s)`, slowest CPU first, and the summary line ends `· <elapsed>s · <cpu>s CPU · load <L> on <C> cores`, because each keeps the existing prefix the tests and people grep for.
- Decided: `RUN_ALL_BUDGET` keeps its name and its 60 s default and now reads CPU seconds, because the knob's job (warn on a costly script) is unchanged and #937 sets the real target from the numbers.
- Decided: the pool test's budget check (`test-02-sleep2.sh`, a sleep that costs no CPU) moves to a stubbed CPU reader, because a sleep can no longer cross a CPU budget; the ordering checks stay as they are.

## References

docs/tests/run-all.sh
docs/tests/test-run-all-summary.sh
docs/tests/lib-work-stub.sh
docs/guides/running-tests.md
docs/tmp/run-all-times

## Grounding

**Touching:** docs/tests/run-all.sh, docs/tests/test-run-all-summary.sh, docs/tests/test-run-all-pool.sh, docs/tests/lib-run-all.sh, docs/guides/running-tests.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-release-src.sh, docs/tests/fixtures/run-all/, docs/tests/test-run-all.sh
**Sources:** `docs/guides/running-tests.md` (test ladder; the budget and timing paragraphs), `docs/project.md` (## Known edges: bash 3.2, timing and load)
**Standards:** `docs/project.md` → **Style:** (scripts run `set -euo pipefail` and stay bash 3.2 safe); `docs/sprintbias/guides/doc-style.md` for the guide text; `docs/guides/running-tests.md` → ## Unit Script Contract for the test changes.
**Terms:**
- None.
**Conflicts:**
- The task names `running-tests.md` ## Timing; the guide has no such heading (the Timing row is in the Unit Script Contract table, and the budget paragraph sits under ## The Ladder) → edit the budget paragraph under ## The Ladder.
- `run-all.sh --help` prints a fixed line range of the header (`sed -n '2,26p'`) → `--help` now prints the whole leading comment block (to the first non-comment line), so a longer header needs no range edit; Test 13 checks its last line shows.
- `docs/project.md` ## Known edges says run-all prints a `slow:` line "for any script over its 60 s budget" (elapsed) → the map changes through `./sprint.sh profile`; list it under ### Doc follow-ups.
- The current budget test in `test-run-all-pool.sh` trips on elapsed time from a sleep fixture → it moves to a stubbed CPU reader (Notes).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/run-all.sh` `run_slot` writes `RC TIMED_OUT SECONDS` (elapsed only); `print_block` and `docs/tmp/run-all-times` record `SECS NAME`; the `slow:` lines compare elapsed seconds with `RUN_ALL_BUDGET`; the summary prints elapsed only and reads no load average.
- `test-run-all-summary.sh` Test 13 and `test-run-all-pool.sh` (lines 23–45) pin the elapsed-time formats; `running-tests.md` describes the budget in elapsed seconds.
- #928 (next) rewrites the same Timing paragraph, so this task waits on it.

### Remaining work
- `run_slot` records CPU seconds (via `times`) beside elapsed; `print_block`, the times file (`ELAPSED NAME CPU`) and the result line carry them.
- Summary line: elapsed, total CPU, load at start and core count; a note when load exceeds the cores; `unknown` where a reader fails, with only the dependent warnings skipped and the exit code kept.
- `slow:` lines read CPU against `RUN_ALL_BUDGET`, slowest CPU first.
- An old two-column or missing times file still orders the run and is rewritten in the new format.
- Tests: stubbed readers for `unknown` and the budget, old-format file, Test 13 doc checks; guide paragraph and `run-all.sh` header/`--help` range updated.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-run-all-summary.sh` — Test 18 "a script's child CPU is read": `script OK (test-02-burn.sh) · 1s · 0s CPU`. `slot_cpu` ran `times` inside `$( )`, a fresh subshell with no reaped children. Fixed: `run_slot` writes `times` to a file in its own shell and `slot_cpu` only parses it.
- `bash docs/tests/test-run-all-pool.sh` — Test 9 "same output at -j 1 and -j 4": `script FAIL alone (test-03-fail.sh) exit=3 · 1s` vs `· 0s`; the alone-retry line kept the old tail the new strip no longer matched. Fixed: the alone lines carry `· Ns · Ms CPU` like every result line.

## Completed

**Summary**: `run-all.sh` now records each script's CPU seconds beside its elapsed time (result lines, `docs/tmp/run-all-times` as `ELAPSED NAME CPU`), judges `RUN_ALL_BUDGET` in CPU seconds, and ends its totals line with total CPU and the load at start, with a busy-machine note and `unknown` where a measure can't be read.

Checks run (each green at the end): `bash docs/tests/test-run-all-summary.sh` (45 passed), `bash docs/tests/test-run-all-pool.sh` (22 passed), `bash docs/tests/test-run-all.sh` (20 passed), `shellcheck -S warning` on the four changed scripts (only SC2337, the `printf | grep -q` pattern these files already use throughout).

All six Done when items ticked.

New tests and what they guard:
- `test-run-all-summary.sh` Test 18: the real `times` reader counts a script's child CPU (an awk loop the script starts), the totals line carries CPU and load, the times file is `ELAPSED NAME CPU`; total CPU sums the scripts; load above the cores prints the busy note and below it does not; stubbed unreadable CPU and load print `unknown`, drop the slow and busy lines and keep exit 0 and exit 1; an old two-column file orders the start slowest first and is rewritten in three columns; no file at all still runs and writes one.
- `test-run-all-summary.sh` Test 13: `--help` (whole header, to its last line) and `running-tests.md` state the CPU budget, the `slow: … CPU` line, the load note and `unknown`.
- `test-run-all-pool.sh` Test 8: result lines end `· Ns · Ms CPU`; the slow line reads CPU (a 2 s sleep at 0 s CPU stays under a 1 s budget while a quick 3 s-CPU script goes over), by a stubbed reader.

### Decided

- Decided: `times` runs in `run_slot`'s own shell and writes to `$BUF/I.times`; `slot_cpu FILE` only parses it, because `times` inside `$( )` or a pipe reports a fresh subshell's zero.
- Decided: the alone-retry runs `run_slot` in a `( )` subshell, because in the main shell `times` would add every child the suite has reaped.
- Decided: the alone-retry lines carry the same `· Ns · Ms CPU` tail as every result line, because one line format keeps the tests' and people's greps simple.
- Decided: the suite's total CPU reads `unknown` when any script's CPU is unreadable, because a partial sum would understate the cost.
- Decided: `--help` prints the whole leading comment block (to the first non-comment line) instead of a fixed `sed` range, because the header grew and a range drifts each time it does.
- Decided: `--slowest` stays on elapsed seconds, because the `slow:` lines already rank by CPU and the scheduler orders by elapsed.
- Decided: the core count for the load note is read apart from `-j` (empty when unreadable, printed `unknown`), per Notes; the busy note needs both load and cores.

### Assumptions

- `times` counts only descendants that were reaped up the tree: a script killed at the cap leaves orphans whose CPU is not counted, so a timed-out script's CPU reads low. The cap already marks that run as failed.

### Edges found

- Subshell measurement: `times` in `$( )` or a pipe reports 0 (the bug in the Test log).
- Retry in the main shell: `times` there would include all earlier slots' CPU; run in a subshell.
- Format drift: the alone-retry line had its own tail; Test 9's -j 1 vs -j 4 comparison caught it.
- Load-dependent output: the totals line and busy note differ between runs, so Test 9's strip removes the load tail and the busy line.
- Round trips (locale): under a comma locale (`LC_ALL=de_DE.UTF-8`), bash 4+ `times` writes `0m1,25s`, so on Linux every script read `unknown CPU` and the slow lines disappeared without notice; macOS `sysctl -n vm.loadavg` writes `{ 4,75 … }`, so the load read `unknown`. Fixed: both readers accept either decimal mark and their awk runs under `LC_ALL=C` (`docs/tests/run-all.sh:221`, `:228`); Test 18 guards it (`test-run-all-summary.sh:138`).
- Neighbors (file mode): the change dropped the executable bit from `test-run-all-pool.sh` and `test-run-all-summary.sh` (100755 → 100644, unlike the other suite scripts). Fixed with `chmod +x`.

### Doc follow-ups

- `docs/project.md` ## Known edges ("Timing and load") — says `run-all.sh` prints a `slow:` line "for any script over its 60 s budget" in elapsed terms; it should read "over its 60 CPU-second budget" and point at the totals line's load note as the quiet-run test. Refresh with `./sprint.sh profile`.

### Files changed

- docs/tests/run-all.sh
- docs/tests/lib-run-all.sh
- docs/tests/test-run-all-pool.sh
- docs/tests/test-run-all-summary.sh
- docs/guides/running-tests.md

### Rules checked

- Each Done when line names its targeted test, a fast check that fails when the behavior breaks — pass (`docs/tests/test-run-all-summary.sh:96`, `docs/tests/test-run-all-pool.sh:22`)
- Each test sets up what it needs (stubs, sandbox) and runs without network or clock — pass (`docs/tests/lib-run-all.sh:49` stub_reader; `docs/tests/test-run-all-summary.sh:138` stubbed sysctl)
- Each test case names the real failure it guards — pass (`docs/tests/test-run-all-summary.sh:138`)
- Edge cases, round trips (what real tools emit across locales and platforms) — fail, fixed (`docs/tests/run-all.sh:221`, `docs/tests/run-all.sh:228`)
- Edge cases, again and after (old two-column times file, none, `--fail-fast` merge) — pass (`docs/tests/test-run-all-summary.sh:150`)
- Edge cases, empty/unreadable measures print `unknown` and keep the exit code — pass (`docs/tests/test-run-all-summary.sh:127`)
- Unit Script Contract: bash 3.2 safe — pass (`docs/tests/run-all.sh:263`, the `times` builtin; Test 18 ran under /bin/bash 3.2)
- Before review: Done when met and **Proof** passed — pass (proof re-run after the fix, below)
- Each Decided: line holds up — pass; the load-reader decision stands, now locale-safe (`docs/tests/run-all.sh:228`)

**Breaker**: 9 cases tried · 2 fixed · 0 filed · $1.10

**Proof**: 2026-12-13 · bash docs/tests/test-run-all-summary.sh; bash docs/tests/test-run-all-pool.sh; bash docs/tests/test-run-all.sh · pass

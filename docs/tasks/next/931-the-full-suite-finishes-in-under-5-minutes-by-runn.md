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

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

Plan close and release wait on the full suite, and the suite is slow. All 11 scripts over 60 s (2026-12-13: `test-work-landing` 138 s, `test-work-resume` 132 s, `test-proof-command` 123 s, and the other `test-work-*` scripts) start a whole stubbed `work` run to check one behavior. Six tuning passes (#860, #878, #881, #882, #883 and the deleted #884) split scripts and cut waits, and none held, because elapsed time on a shared machine swings with load (a VM and Spotlight doubled it on 2026-12-11). Measure the suite by what a busy machine does not move: CPU seconds per script and the load at start, so #937 can pick which scripts to cut from real numbers.

## Done when (automated)

- [ ] Goal (the full suite reports what each script costs): `run-all.sh` records each script's CPU seconds (user + system, children included) beside its elapsed seconds in `docs/tmp/run-all-times`, and the `slow:` warning reads CPU seconds against `RUN_ALL_BUDGET`. `bash docs/tests/test-run-all-summary.sh`
- [ ] The summary prints the suite's elapsed time, total CPU seconds and the load average at start; a run started with load above the core count says its elapsed time does not count against the budget. `bash docs/tests/test-run-all-summary.sh`
- [ ] A missing measure ends in a plain line and a normal run: where CPU time or the load average cannot be read, the summary prints `unknown` for it, skips only the warnings that need it, and keeps the exit code of the scripts; the test forces both by a stubbed reader. `bash docs/tests/test-run-all-summary.sh`
- [ ] A `docs/tmp/run-all-times` in the old format (elapsed only), or none, still orders the run slowest first and is rewritten in the new format; the scheduler's ordering tests pass unchanged. `bash docs/tests/test-run-all-pool.sh`, `bash docs/tests/test-run-all-summary.sh`
- [ ] The `--fail-fast` merge and every other `test-run-all.sh` check pass with the new file format. `bash docs/tests/test-run-all.sh`
- [ ] `docs/guides/running-tests.md` (the budget paragraph under ## The Ladder) and the `run-all.sh` header (and its `--help`) say the budget reads CPU seconds and how the load note reads, on top of #928's wording there. `bash docs/tests/test-run-all-summary.sh`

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

<!-- sb:hint  Related docs or files, one path per line. -->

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
- `run-all.sh --help` prints a fixed line range of the header (`sed -n '2,26p'`) → a longer header widens that range so `--help` still shows it whole.
- `docs/project.md` ## Known edges says run-all prints a `slow:` line "for any script over its 60 s budget" (elapsed) → the map changes through `./sprint.sh profile`; list it under ### Doc follow-ups.
- The current budget test in `test-run-all-pool.sh` trips on elapsed time from a sleep fixture → it moves to a stubbed CPU reader (Notes).

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

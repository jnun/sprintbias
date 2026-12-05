# Task 779: The suite runs its scripts in parallel and reports each failure with its cause

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: none
**Dependents**: 780
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

The full suite ends with a long log and a bare list of failed script names. A person or a fix pass must dig through every block to find what broke and why. The suite should finish fast and lead with the cause: which script failed, its first failing case, what it expected and got, and how to rerun it alone. A person who wants only the first break should get it without waiting for the rest.

## Done when (automated)

- [x] `run-all.sh` runs its scripts in parallel. `bash docs/tests/test-run-all.sh`
- [x] Its summary lists each failing script first, with its first failing case, the expected and actual result, and the command to rerun that script alone. `bash docs/tests/test-run-all.sh`
- [x] Each failure kind gets a cause line in the summary, one check per case: a script with a `FAIL:` line (that line and its indented detail), a script that exits non-zero with no `FAIL:` line (its last output lines), and a time-out (`timed out after Ns`). `bash docs/tests/test-run-all.sh`
- [x] Each script block still ends `script OK (<name>)` / `script FAIL (<name>)`, so `sprintbias_failing_tests` in polish-lib.sh reads the same names. `bash docs/tests/test-run-all.sh` and `bash docs/tests/test-polish-routing.sh`
- [x] `run-all.sh --fail-fast` stops at the first failing script: it launches no more scripts, stops every running slot's tree, skips the alone retry, prints the summary with that failure's cause and exits 1; nothing it started lingers. `bash docs/tests/test-run-all.sh`
- [x] `--help` and docs/guides/running-tests.md describe the cause summary and `--fail-fast`. `bash docs/tests/test-run-all.sh`

## Signoff (human)

## Notes

- Decided: the parallel half is already built (the job pool, `-j N`, `RUN_ALL_JOBS`, proven by test-run-all.sh Test 9); the work is the cause summary and `--fail-fast`, because that is what is missing.
- Decided: the cause is read from the script's own output (the first line starting `FAIL`, `✗` or `not ok`, plus its indented lines that follow, capped at a few lines), because the unit-script contract already prints expected/actual on that line; scripts are not rewritten for this task.
- Decided: the rerun command is `bash docs/tests/<name>` (with its path relative to the repo root), because that is the one-script form in running-tests.md.
- Decided: a script that fails in the batch and again alone shows the cause from its alone run; a flaky script stays under Flaky with no cause block, because only real breakage needs digging.
- Decided: under `-j N`, "first failing script" is the first to finish with a fail, because order of finish is what fail-fast saves time on.
- Consequence: maintainers gain `run-all.sh --fail-fast`, was none, because a fix loop wants the first break quickly.
- Decided: no CHANGELOG bullet, because run-all.sh is dev-only and never ships.

## References

docs/tests/run-all.sh
docs/tests/test-run-all.sh
docs/tests/fixtures/run-all/
docs/guides/running-tests.md
docs/sprintbias/scripts/polish-lib.sh

## Grounding

**Touching:** docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/tests/fixtures/run-all/, docs/guides/running-tests.md (its run-all paragraphs)
**Uses:** docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/lib.sh
**Sources:** `docs/guides/running-tests.md` (tiers 0–3 test ladder and unit-script contract)
**Standards:** `docs/guides/running-tests.md` → Unit Script Contract (the `FAIL:` line and `Results:` shape the cause is read from); `docs/sprintbias/guides/test.md` → Edge cases (one check per failure kind)
**Terms:**
- None.
**Conflicts:**
- The title says "runs its scripts in parallel" as new work; run-all.sh already runs a parallel pool (`-j N`) → that outcome counts as complete and the work is the summary and `--fail-fast`.
- polish-lib.sh parses `script FAIL (<name>)` from the suite log → the new summary keeps that line shape unchanged.


## Questions

**Status: READY**

### Already complete
- Parallel runs: `docs/tests/run-all.sh` runs a job pool (`-j N`, `RUN_ALL_JOBS`, CPU count by default), slowest-first start, discovery-order output, run-alone list, per-script cap and alone retry with Flaky list; `docs/tests/test-run-all.sh` Test 9 proves -j 4 matches -j 1 and overlaps.
- Summary today: totals plus a `Failed:` list of names only; the alone retry greps up to 20 FAIL lines, but the batch failures and the summary carry no cause or rerun command.
- No `--fail-fast` option (unknown options exit 2).

### Remaining work
- Summary leads with each failing script: its first failing case with expected/actual (from its `FAIL` line and detail), and `bash docs/tests/<name>` to rerun it; cause lines for no-FAIL-line exits and time-outs.
- `--fail-fast`: stop launching, stop running slots' trees, skip the retry, print the summary, exit 1.
- Keep `script FAIL (<name>)` lines for polish-lib.sh; update `--help` (its `sed -n` line range) and running-tests.md.
- New cases in test-run-all.sh (fixtures under docs/tests/fixtures/run-all/) for each failure kind and for `--fail-fast`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `run-all.sh` now ends with each failing script first, each with its cause (first FAIL line and detail, last output lines, or the time-out) and its rerun command, and `--fail-fast` stops at the first failure. Tests run: `bash docs/tests/test-run-all.sh` (79 passed), `bash docs/tests/test-polish-routing.sh` (43 passed), `bash docs/tests/test-commands.sh`.

### Decided
- Decided: fixed removed the cut-off Decided line about the cause reader from the task notes, because it was a truncated copy of the full Decided line below it
- Decided: fixed the block header and --list strip the repo root as a quoted prefix, as the rerun line already does,, because a repo path with brackets printed them absolute
- Decided: fixed run-all.sh --fail-fast now keeps the last run's time for each script it did not finish, because the stop rewrote docs/tmp/run-all-times with only the finished scripts, so the next full run lost its slowest-first start order
- Decided: fixed the rerun command stripped the repo root as an unquoted pattern, so a repo path with brackets printed an absolute, unpasteable rerun; the prefix is now quoted, because `${x#$ROOT/}` treats [..] as a glob
- Decided: the cause keeps the indent of the detail under the FAIL line (relative to that line) and stops at the first line not more indented or blank, capped at 6 lines, because the unit-script contract prints expected and actual indented under the FAIL line.
- Decided: a script with no FAIL line shows `exit N with no FAIL line; its last output:` and its last 5 non-blank lines; one with no output shows `exit N with no output`, because an empty cause would leave the person digging again.
- Decided: the summary order is totals, the `--fail-fast` stop line, Failed (with causes), Flaky, Slowest, because failures lead.
- Decided: the alone retry prints only its result line; the 20 FAIL lines it grepped are deleted, because the summary now carries the cause.
- Decided: under `--fail-fast`, scripts that finished before the stop still print their blocks, and the summary counts what was not run or stopped, because the totals then stay honest.
- Consequence: maintainers gain `run-all.sh --fail-fast`, was none, because a fix loop wants the first break quickly.
- Decided: the cause reader caps its lines inside awk, with no `head` in the pipe, because a FAIL line over a long indented dump closed the pipe early and pipefail with set -e ended the suite with exit 141 before its summary (test-run-all.sh Test 15, fixture fail-long.sh).
- Decided: the rerun command strips the repo root as a quoted prefix, because a repo path with brackets left it absolute and broken to paste (test-run-all.sh Test 15).

### Edges found
- Empty: a script that exits non-zero with no output (fixture silent.sh).
- Again and after: a script that fails in the batch and again alone with a different FAIL line shows the alone run's (fixture twice.sh).
- Neighbors: `sprintbias_failing_tests` (polish-lib.sh) reads the same four names from a summary log.
- `--fail-fast` on a green suite runs everything and exits 0.

### Files changed
- docs/tests/run-all.sh
- docs/tests/test-run-all.sh
- docs/tests/fixtures/run-all/fail-case.sh
- docs/tests/fixtures/run-all/silent.sh
- docs/tests/fixtures/run-all/twice.sh
- docs/tests/fixtures/run-all/fail-after-mark.sh
- docs/tests/fixtures/run-all/fail-long.sh
- docs/guides/running-tests.md

**Proof**: 2026-12-02 · bash docs/tests/test-run-all.sh · pass

**Breaker**: 9 cases tried · polish


**Polished**: 2026-12-05 · 6 fixed · 0 filed

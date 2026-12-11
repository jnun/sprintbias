# Task 847: Each test script has a timeout of its own

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof.sh, docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

A task's Tests command or the full suite can hang on a network port, a prompt or a watcher, and the run waits with it until the session timeout, an hour or more later. In one real case an API suite hung for more than 24 minutes in an unrelated test before the 1800-second silence watchdog stopped it. `Check:` lines already stop after 300 seconds. The Tests commands that proof runs and the TEST_SUITE run in polish need a limit of their own, so a hang costs minutes instead of the task's whole budget.

## Done when (automated)

- [x] Each Tests command that proof runs stops after TEST_TIMEOUT seconds (config key in `default.conf`, default 900, `0` = no limit, a bad value warns once and reads 900), its whole process tree is killed, and the task's `## Test log` records `test hung: <command> (<N>m)` with the output tail; `bash docs/tests/test-proof.sh`.
- [x] A timed-out Tests command is a failure that is never rerun: proof exits non-zero with no Proof line, and nothing it started is still running afterwards; `bash docs/tests/test-proof.sh`.
- [x] A hang files or notes one bug through `sprintbias_flaky_bug` (flaky-lib.sh), with `timed out after <N>s` as its exit and the last output lines before the stop; `bash docs/tests/test-proof.sh`.
- [x] The TEST_SUITE run in polish stops under the same limit and reads as red with `test hung: <suite> (<N>m)` in SB_SUITE_FAIL, so the repair round gets that cause; polish carries on to its findings and never reads it as green or crashes; `bash docs/tests/test-polish-routing.sh`.
- [x] `default.conf`, `help proof` and `help polish` name TEST_TIMEOUT and its default; `bash docs/tests/test-docs.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Put the limit inside `sprintbias_run_reruns` (lib.sh) and run each attempt through `sprintbias_run_bounded`, which already kills the marked tree and returns 124. Proof and polish both call it, so one change covers both.
- Keep the tee mode working: proof streams the command's output live while the limit applies.
- run-all.sh is this repo's own runner. It keeps its own per-script cap (RUN_ALL_TIMEOUT, 400 s); TEST_TIMEOUT bounds the whole suite command around it.
- lib.sh is at 5990 lines, against the 6000-line cap in test-policy.sh (#842). Keep the addition small.
- Consequence: a new team config key TEST_TIMEOUT (seconds, default 900, 0 = off) bounds each Tests command and the TEST_SUITE run, was none, because a hung test held the run for an hour or more.
- Decided: the default is 900 s instead of 600, because a whole project suite (the field report was an API suite) can honestly run past 10 minutes, and 15 minutes still cuts the hour-long wait to a quarter.
- Decided: TEST_TIMEOUT lives in `default.conf` beside PROOF_RERUNS and is documented in help proof and help polish, not help config, because `config set` writes only the person's own keys and TEST_TIMEOUT is a team setting like TEST_SUITE (#853 covers config set for that one).
- Decided: a time-out is never rerun, because a hang usually repeats and a rerun spends another full limit; this matches run-all.sh, which never retries a timed-out script.
- Decided: the hang is reported through the existing flaky-test filer, because it already accepts `timed out after Ns` as the exit and dedupes by command.

## References

docs/sprintbias/lib.sh (sprintbias_run_reruns, sprintbias_run_bounded, sprintbias_kill_marked, sprintbias_run_checks)
docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/polish-lib.sh (_sb_polish_suite)
docs/sprintbias/scripts/flaky-lib.sh (sprintbias_flaky_bug)
docs/sprintbias/default.conf
docs/sprintbias/help/proof.md
docs/sprintbias/help/polish.md

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/default.conf, docs/sprintbias/help/proof.md, docs/sprintbias/help/polish.md, docs/tests/test-proof.sh, docs/tests/test-polish-routing.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/flaky-lib.sh, docs/tests/lib-work-stub.sh
**Sources:** `docs/project.md` (map, Known edges: Bash 3.2, Signals, Test harness), `docs/sprintbias/default.conf` (config keys and defaults), `docs/sprintbias/help/proof.md` and `docs/sprintbias/help/polish.md` (command contracts), `CHANGELOG.md` (user-facing changes)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding, ## Docs in step; `docs/sprintbias/guides/test.md` → ## Edge cases; `docs/guides/running-tests.md` → targeted scripts per task
**Terms:**
- None.
**Conflicts:**
- The original Done when asked for TEST_TIMEOUT in `help config`, but `config set` writes only the person's local keys → document it in default.conf, help proof and help polish (Decided in Notes).
- #858, #849 and #854 also change polish-lib.sh → shared file, not a prerequisite; work runs them in sequence.

## Questions

**Status: READY**

### Already complete
- `sprintbias_run_bounded` (lib.sh) already bounds a command, kills its marked tree on expiry and returns 124; `sprintbias_run_checks` uses it for `Check:` lines (300 s).
- `sprintbias_flaky_bug` (flaky-lib.sh) already accepts `timed out after Ns` as SB_FAIL_RC.
- run-all.sh caps each script at RUN_ALL_TIMEOUT (400 s), and `_sb_polish_suite` already treats a script that run-all reports as timed out as real, with no rerun.
- Missing: `sprintbias_run_reruns` (the runner for proof and polish) has no limit, and no TEST_TIMEOUT key exists anywhere.

### Remaining work
- Add TEST_TIMEOUT to default.conf with a reader (default 900, 0 = off, a bad value warns and reads 900).
- Bound each attempt in `sprintbias_run_reruns` with `sprintbias_run_bounded`; on 124, stop rerunning and report `test hung: <cmd> (<N>m)`.
- proof.sh: log the hang under ## Test log, file it through `sprintbias_flaky_bug`, and exit non-zero.
- polish-lib.sh: a suite time-out sets SB_SUITE_RC non-zero and SB_SUITE_FAIL to the hang line.
- Document in help proof and help polish; add cases to test-proof.sh (a `sleep` past a 2 s limit, no survivors, `0` = off, a bad value) and test-polish-routing.sh; add a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Each proof Tests command and polish's TEST_SUITE run now stop after TEST_TIMEOUT seconds (default 900), killing the tree, never rerunning, logging `test hung: …` and filing the hang as a flaky-test bug. Tests run: `bash docs/tests/test-proof.sh` (427 pass), `bash docs/tests/test-polish-routing.sh` (186 pass), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`.

### Decided

- Consequence: a new team config key TEST_TIMEOUT (seconds, default 900, 0 = off) bounds each Tests command and the TEST_SUITE run, was none, because a hung test held the run for an hour or more.
- Decided: the limit lives once in `sprintbias_run_reruns`, so polish's per-script reruns and fix re-runs get it too, because every test run the shell starts can hang the same way.
- Decided: a hang is told from a command that exits 124 on its own by the elapsed time reaching the limit, because a test may itself use `timeout`.
- Decided: the `(<N>m)` label prints seconds below one minute (`(2s)`), because `(0m)` would misstate a short limit.
- Decided: PROOF_RERUNS and TEST_TIMEOUT share one whole-number reader (`_sprintbias_cfg_whole`), because it keeps lib.sh under its 6000-line cap and both keys need the same parse and warning.
- Decided: the flaky-test bug for a hang says it "hung and was stopped … by TEST_TIMEOUT" instead of "failed, then passed on a rerun", because the hang was never rerun; it keeps the `Flaky test: <cmd> (` title so it dedupes like any flake.
- Decided: TEST_TIMEOUT is read once per process, because proof runs several commands and a bad value should warn once.

### Edges found

- timing: a command that exits 124 by itself before the limit stays an ordinary failure and reruns.
- process tree: a hung test that backgrounds a child leaves nothing running (tested with a backgrounded `sleep`).
- config: `0` turns the limit off; `abc` warns once and reads 900.

### Notes for review

- `bash docs/tests/test-policy.sh` fails 3 word caps (help/*.md total 11192 of 11000, help/work.md, the chat prompt). The help total was already over from other in-flight changes to work.md, ship.md and polish.md; this task adds about 55 words to proof.md and polish.md. Left for the owners of those files.
- `docs/sprintbias/scripts/flaky-lib.sh` (listed under Uses) gained the hang wording above.

### Files changed

- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/proof.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/flaky-lib.sh
- docs/sprintbias/default.conf
- docs/sprintbias/help/proof.md
- docs/sprintbias/help/polish.md
- docs/tests/test-proof.sh
- docs/tests/test-polish-routing.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-proof.sh; bash docs/tests/test-polish-routing.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed

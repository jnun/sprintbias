# Task 789: Polish trusts the suite's own verdict and a timed-out script stays red

**Feature**: none
**Created**: 2026-12-04
**Plan**: 54
**From plan**: 53
**Depends on**: none
**Dependents**: 790, 793
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh, docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

At plan close, polish runs the full suite and then reruns every failed script alone, even though `docs/tests/run-all.sh` already did that and printed its verdict. Polish ignores run-all's "Flaky (failed beside the others, passed alone)" list and its guard that reads more than `RUN_ALL_RETRY_MAX` failures as real breakage. It also treats a script that hit the time cap as an ordinary failure, reruns it alone, and files it as flaky when it passes. One loaded suite run on 2026-12-04 produced six flaky-test bugs this way (bugs 15–20), four of them for scripts that only timed out. Polish should read run-all's verdict and file what run-all reports.

## Done when (automated)

- [x] When the suite is `run-all.sh`, polish reads its summary: scripts under "Failed" go to the fix step, scripts under "Flaky (… passed alone)" are filed as flaky, and polish starts no rerun of its own. `bash docs/tests/test-polish-routing.sh`
- [x] A suite with nothing under "Failed" counts green. `bash docs/tests/test-polish-routing.sh`
- [x] A script that ends `timed out after Ns` stays a failure: `sprintbias_failing_tests` names it for the fix step, and polish never files it as flaky. `bash docs/tests/test-polish-routing.sh`
- [x] When run-all skips retries because more than `RUN_ALL_RETRY_MAX` scripts failed, polish sends the run to the fix step and files no flaky bugs. `bash docs/tests/test-polish-routing.sh`
- [x] A custom `TEST_SUITE` that is not run-all keeps today's rerun-once rule from #780. `bash docs/tests/test-polish-routing.sh`
- [x] `help/polish.md` step 1, the polish sentence under **Rerun** in `help/proof.md`, and the `PROOF_RERUNS` comment in `default.conf` say polish follows the suite's own verdict; Test 9 in `test-polish-routing.sh` checks the new proof.md wording. `bash docs/tests/test-polish-routing.sh`, `bash docs/tests/test-commands.sh` and `bash docs/tests/test-docs.sh`
- [x] run-all.sh's own behavior is unchanged. `bash docs/tests/test-run-all.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Decided: run-all owns the rerun-alone judgment, because it knows about concurrency and already retries; polish only routes what run-all reports.
- A time-out is a hang or slowness signal. #791 makes heavy scripts finish inside the cap under load; this task keeps a time-out red so a real hang is never hidden.
- Decided: polish knows it holds run-all's verdict when the suite log carries run-all's summary line (`▸ Suite: N passed, M failed (of T scripts)`), not by matching the TEST_SUITE text, because a wrapped or quoted command still runs run-all and the log is what polish reads.
- Decided: the retry-skipped case needs no special path: run-all then lists every failure under "Failed" and prints no "Flaky" list, so routing "Failed" to the fix step and filing only the "Flaky" list covers it; the test proves it with a summary of more than `RUN_ALL_RETRY_MAX` failures.
- Decided: on the custom-suite rerun-once path, a script whose `script FAIL (<name>)` line says `timed out after` goes straight to the fix step with no rerun, because a time-out is a hang signal there too.
- Decided: a flaky bug polish files from run-all's "Flaky" list carries that script's own command and block from the suite log; #790 sharpens what the bug quotes.
- Decided: `help/proof.md`'s sentence about polish's suite changes with step 1 of `help/polish.md`, because Test 9 checks it against the rule this task replaces.

## References

docs/sprintbias/scripts/polish-lib.sh (`_sb_polish_suite`, `sprintbias_failing_tests`)
docs/tests/run-all.sh (`print_block`, the retry block and its summary)
docs/tasks/review/780-a-failing-suite-reruns-only-its-failed-scripts.md
docs/guides/running-tests.md
docs/sprintbias/help/polish.md
docs/sprintbias/help/proof.md
docs/sprintbias/default.conf

## Grounding

**Touching:** docs/sprintbias/scripts/polish-lib.sh, docs/tests/test-polish-routing.sh, docs/sprintbias/help/polish.md, docs/sprintbias/help/proof.md, docs/sprintbias/default.conf, CHANGELOG.md
**Uses:** docs/tests/run-all.sh, docs/sprintbias/lib.sh
**Sources:** `docs/guides/running-tests.md` (run-all's retry-alone and Flaky rule), `docs/sprintbias/help/_registry` (polish and proof help pages), `CONTRIBUTING.md` (change steps, CHANGELOG entry)
**Standards:** `docs/guides/running-tests.md` → run-all retry block (a script that passes alone is Flaky; a time-out is not retried; more than `RUN_ALL_RETRY_MAX` failures is real breakage); `docs/sprintbias/guides/doc-style.md` for the help wording.
**Terms:**
- None. (The project map lists no glossary.)
**Conflicts:**
- `help/proof.md` (**Rerun**) and `test-polish-routing.sh` Test 9 state the #780 rule that polish reruns each failed suite script alone → the work rewrites that sentence and its check to the suite's-own-verdict rule.
- #780 (in review) built the rerun-once path in `_sb_polish_suite` → it stays for a custom TEST_SUITE; a run-all log takes the new path.

## Questions

**Status: READY**

### Already complete
- `docs/tests/run-all.sh` already retries each non-timed-out failure alone, lists passes under "Flaky (failed beside the others, passed alone)", leaves time-outs under "Failed" marked `(timed out)`, and skips retries past `RUN_ALL_RETRY_MAX`.
- `sprintbias_failing_tests` in `polish-lib.sh` already names a timed-out script (`script FAIL (x) timed out after Ns`) for the fix step; Test 9 covers it.
- A suite that exits 0 already counts green in `_sb_polish_suite`.
- Gap: `_sb_polish_suite` still reruns every named script alone and files a flaky bug on a pass, time-outs included, whatever run-all reported; `help/polish.md` step 1, `help/proof.md` and the `PROOF_RERUNS` comment still describe that rule.

### Remaining work
- In `_sb_polish_suite`, when the log carries run-all's summary: route the scripts under "Failed" to the fix step (`SB_SUITE_TESTS`, `SB_SUITE_FAIL`), file one flaky bug per script under "Flaky", start no rerun; nothing under "Failed" counts green.
- On the custom-suite path keep the rerun-once rule, but send a timed-out script straight to the fix step.
- Add `test-polish-routing.sh` cases: run-all summary with Failed and Flaky, Flaky only (green), a time-out (red, no flaky bug, no rerun), more than `RUN_ALL_RETRY_MAX` failures (fix step, no flaky bug), a custom suite (rerun once, as today).
- Update `help/polish.md` step 1, `help/proof.md` **Rerun**, the `PROOF_RERUNS` comment in `default.conf`, Test 9's wording check, and add a `### Fixed` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Polish now routes what run-all.sh's summary reports (Failed to the fix, Flaky to a flaky-test bug, no reruns of its own), and a timed-out script stays a failure on every path.

Tests run: `bash docs/tests/test-polish-routing.sh` (97 passed), `bash docs/tests/test-run-all.sh` (81 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`. Test 10's new checks fail 18 of 28 against the old `polish-lib.sh`.

### Decided
- Decided: fixed help/polish.md step 1 said the log "ends in" the Suite summary; it now says the log carries it (the last one counts) and names the `Failed:` and `Flaky (` lists, because run-all prints those lists after the summary and polish reads the last summary line, so "ends in" told a suite author the wrong format
- Decided: polish spots run-all's verdict by the last `▸ Suite: N passed, M failed (of T scripts)` line in the log and reads only the Failed and Flaky lists after it, because a script's own block in the log can carry a nested run-all's output (test-run-all.sh), and only the last summary is the suite's.
- Decided: the run-all log is read even when the suite exits 0, because a Flaky-only run exits 0 and its flaky bugs still need filing.
- Decided: the fix step's failing output for a run-all suite is run-all's own Failed section (cause and `rerun:` line per script), because it is the shortest exact account and leaves flaky scripts out.
- Decided: `help/polish.md` describes the summary line, not `docs/tests/run-all.sh`, because the help page ships to projects that have no run-all.sh; any suite that prints that summary gets the same routing.
- Decided: Test 10 runs a real copy of run-all.sh on a sandbox suite (a script that fails once then passes, one that sleeps past `RUN_ALL_TIMEOUT=2`), because a hand-written log could drift from run-all's real format.
- Decided: help/polish.md step 1 says the log "carries" the summary (the last one counts) and names the `Failed:` and `Flaky (` lists, was "ends in", because run-all prints its lists after the summary and polish reads the last summary line, so a suite author reading "ends in" would format the wrong log.

### Edges found
- exit code: a Flaky-only run-all suite exits 0, so the old `rc -eq 0` shortcut would have skipped filing its flaky bug.
- set -e: `grep` with no match inside a pipeline under `pipefail` would stop polish; each such grep is guarded.

### Tests added
- Test 10 in `test-polish-routing.sh` guards: polish adds no rerun beside run-all's own; Failed goes to the fix and Flaky to one bug with that script's own block and exit code; Flaky-only counts green; a time-out stays red with no flaky bug; past `RUN_ALL_RETRY_MAX` every failure goes to the fix with no bug; a custom suite keeps rerun-once and sends a time-out straight to the fix.
- Test 9 now checks `help/proof.md` states the suite's-own-verdict rule and no longer the #780 rule.

### Files changed
- docs/sprintbias/scripts/polish-lib.sh
- docs/tests/test-polish-routing.sh
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/proof.md
- docs/sprintbias/default.conf
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-polish-routing.sh && bash docs/tests/test-run-all.sh · pass

**Breaker**: 10 cases tried · polish

**Polished**: 2026-12-05 · 7 fixed · 0 filed

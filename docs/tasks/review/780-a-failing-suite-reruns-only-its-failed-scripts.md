# Task 780: A failing suite reruns only its failed scripts

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: 779
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

At plan 46's close, the suite failed on a real bug. Polish reran the whole suite twice before it fixed anything, because `_sb_polish_suite` reruns the full `TEST_SUITE` up to `PROOF_RERUNS` times. A rerun only helps a flaky test, and a full rerun costs a full suite each time. Polish should run the suite once, rerun only the scripts that failed, and send a script that fails again straight to the fix.

## Done when (automated)

- [x] When the suite fails and its log names failed scripts (`script FAIL (<name>)` lines that `sprintbias_failing_tests` reads), polish runs the full suite once and then reruns each named script once, alone; the full suite never reruns. `bash docs/tests/test-polish-routing.sh`
- [x] A rerun script that fails again goes straight to the fix step: the suite reads red and the lane's failing output, the filed fix task's text and its **Tests** carry only the scripts that failed again. `bash docs/tests/test-polish-routing.sh`
- [x] A rerun script that passes is reported as flaky (one flaky-test bug per script, filed through `sprintbias_flaky_bug` with that script's command); when every failed script passes on rerun, the suite counts green. `bash docs/tests/test-polish-routing.sh`
- [x] A failing suite whose log names no scripts gets no rerun and goes straight to the fix step. `bash docs/tests/test-polish-routing.sh`
- [x] The suite run after the lanes (the second `_sb_polish_suite` call) follows the same rules. `bash docs/tests/test-polish-routing.sh`
- [x] `help/polish.md` step 1 and the `PROOF_RERUNS` comment in `default.conf` describe the new rule. `bash docs/tests/test-commands.sh` and `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: each failed script reruns once, because one rerun tells flaky from real and `run-all.sh` already retries its own failures alone; `PROOF_RERUNS` keeps governing `proof` only.
- Decided: the rerun command is the script path run the way `proof` runs a Tests path (`bash docs/tests/<name>`, or `TEST_RUN` for a non-.sh file), because that is the project's one-script form.
- Decided: a suite log with no script names (a plain `npm test`) gets no rerun, because a whole-suite rerun is the waste this task removes and the fix lane re-runs the test anyway.
- Decided: a mix of flaky and real failures files the flaky bugs and sends only the real ones to the fix, because only real breakage needs a lane.
- Decided: the shared helper stays in `polish-lib.sh` (or `lib.sh` beside `sprintbias_run_reruns` if a second caller appears), because polish is the only caller today.
- Decided: one CHANGELOG bullet under ### Changed, because polish's suite behavior is user-facing.

## References

docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/polish.md
docs/sprintbias/default.conf
docs/tests/test-polish-routing.sh
docs/tests/run-all.sh

## Grounding

**Touching:** docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/help/polish.md, docs/sprintbias/default.conf, docs/tests/test-polish-routing.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/run-all.sh, docs/sprintbias/scripts/polish.sh
**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `DOCUMENTATION.md` (polish's place in the flow), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/guides/test.md` → Edge cases (one check per case: all-real, all-flaky, mixed, unnamed); `docs/guides/running-tests.md` → Unit Script Contract (the `script FAIL (<name>)` line polish reads)
**Terms:**
- None.
**Conflicts:**
- `help/polish.md` and `default.conf` say polish reruns per `PROOF_RERUNS` → they change to the one-rerun-per-failed-script rule; `proof` keeps `PROOF_RERUNS`.
- Task 779 reshapes `run-all.sh`'s summary → this task reads only the `script FAIL (<name>)` line 779 keeps, so it waits on 779.


## Questions

**Status: READY**

### Already complete
- `run-all.sh` already reruns its own failed scripts alone and lists flaky ones (its retry block); its block lines `script FAIL (<name>)` are what `sprintbias_failing_tests` (polish-lib.sh) parses.
- `sprintbias_flaky_bug` and `sprintbias_run_reruns` (lib.sh) exist and can be reused per script.
- Not done: `_sb_polish_suite` (polish-lib.sh) reruns the whole `TEST_SUITE` up to `PROOF_RERUNS` (default 2) times — the double full rerun the Problem describes. test-polish-routing.sh has no suite case.

### Remaining work
- `_sb_polish_suite`: one full suite run; on red, rerun each named failed script once; flaky passes file a bug each; only still-failing scripts feed `SB_SUITE_FAIL` and the filed **Tests**; no names → no rerun.
- test-polish-routing.sh cases: a stub `TEST_SUITE` that counts its runs, with real fail, flaky, mixed, and unnamed-failure cases.
- Update help/polish.md step 1, the default.conf `PROOF_RERUNS` comment, and CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Polish now runs a failing suite once, reruns each script its log names once alone, files the ones that pass as flaky bugs and sends only the ones that fail again to the fix.

Tests run: `bash docs/tests/test-polish-routing.sh` (65 pass), `test-commands.sh`, `test-docs.sh`, `test-run-all.sh` (79), `test-proof.sh` (407), `test-profile.sh` (215), `test-promote.sh` (220), `test-work-pipeline.sh` (78) — all green.

### Decided
- Decided: fixed help/proof.md and the PROOF_RERUNS comment in default.conf now say polish's full suite reruns each failed script once at most, because both said it had no reruns of its own, while _sb_polish_suite still reruns each named script of a suite other than run-all.sh once, alone
- Decided: fixed help/proof.md and the `PROOF_RERUNS` comment in default.conf now say polish's full suite reruns each failed script once at most, because both said it had no reruns of its own, while `_sb_polish_suite` still reruns each named script of a suite other than run-all.sh once, alone
- Decided: fixed help/proof.md now says polish's full suite reruns only its failed scripts, once each, alone, because it still promised "the full suite in polish follows the same rule" (PROOF_RERUNS), which #780 replaced
- Decided: `_sb_polish_suite` reads the failed scripts through `sprintbias_failing_tests "" LOG`, because that keeps one parser for the `script FAIL (<name>)` line and the empty suite argument stops it from falling back to the suite command.
- Decided: `_sb_polish_suite` sets `SB_SUITE_TESTS` and the after-lanes filing uses it, because the filed **Tests** must name only the scripts that failed again, which the raw suite log cannot tell apart.
- Decided: a flaky script's bug note reads "1 of 2 runs failed" with the suite's exit code and failing output, because that is the run that failed and `sprintbias_flaky_bug` reads its counts from `SB_RUNS`/`SB_FAILS`.
- Decided: each rerun writes its own log beside the suite log (`…-suite-rerun-<name>.log`), and the fix lane gets each real script's rerun output headed `script FAIL (<name>) again alone: <cmd>`, because the rerun's output is the current failure and the header keeps the lane routing on the script name.
- Decided: the repair rounds after the lanes still verify with the full suite command, because they check a fix, not a flake; trimming that to the failed scripts is a separate speed change left as it is.

### Edges found
- all-real: one named script fails again → red, Tests = that script, no flaky bug.
- all-flaky: every named script passes alone → green, one bug per script.
- mixed: flaky bug noted on the existing bug, only the real script reaches Tests and the failing output.
- unnamed: a plain failing suite → no rerun, the suite's own output goes to the fix.

### Files changed
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/help/polish.md
- docs/sprintbias/default.conf
- docs/tests/test-polish-routing.sh
- CHANGELOG.md

**Proof**: 2026-12-02 · bash docs/tests/test-polish-routing.sh · pass

**Breaker**: 14 cases tried · polish


**Polished**: 2026-12-05 · 6 fixed · 0 filed

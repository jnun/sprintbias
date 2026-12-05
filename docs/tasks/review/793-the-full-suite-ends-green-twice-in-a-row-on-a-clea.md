# Task 793: The full suite ends green twice in a row on a clean tree

**Feature**: none
**Created**: 2026-12-04
**Plan**: 54
**From plan**: none
**Depends on**: 789, 790, 791, 792
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

Plan 54 exists so the full suite reads green on a healthy tree and red only on a real break. Each member proves its own piece with its own tests; only the full suite, run with all four fixes in place, shows the whole goal holds under real load. This task is the plan's last step: it runs every test and repairs whatever still fails.

## Done when (automated)

- [x] Two full runs of `bash docs/tests/run-all.sh` in a row, after #789–#792 have landed, both exit 0 and print "All selected scripts green.", with nothing under "Failed", nothing under "Flaky", and no script "timed out". `bash docs/tests/run-all.sh`
- [x] The list of files in docs/bugs/ is the same before and after the two runs, so no new flaky-test bug lands from them. `ls docs/bugs/` before and after `bash docs/tests/run-all.sh`
- [x] A failure, flaky entry or time-out in either run is fixed at its cause in the member's area (heavy limit in run-all.sh, a timing check in its test script, or polish routing), the fixed script passes alone, and both runs are repeated from the start. `bash docs/tests/<the fixed script>.sh`, then `bash docs/tests/run-all.sh` twice

## Signoff (human)

None — the two suite runs prove the goal.

## Notes

- Decided: the full-suite proof lives in this one last task rather than in #791, because a task's worker leaves the full suite to plan close and this run checks all four fixes together.
- Decided: keep the 400 s cap (`RUN_ALL_TIMEOUT`) and the retry guard (`RUN_ALL_RETRY_MAX`) at their defaults for both runs, because the goal is green under the settings people actually use.
- Decided: a clean tree means no test processes or sandboxes left from an earlier run (check `ps` for orphaned test-*.sh before each run, per #633 in docs/project.md ## Known edges) and `SPRINTBIAS_FAST` unset in the shell (#584, #516); it does not mean a clean git status, because git state is the person's.
- Decided: "no new flaky-test bug" is checked by comparing `ls docs/bugs/` before and after, because run-all.sh itself files no bugs; polish and proof file them from run-all's Flaky list (`sprintbias_flaky_bug` in lib.sh), so an empty Flaky list plus an unchanged docs/bugs/ covers both paths.
- Decided: run the two runs plainly with `bash docs/tests/run-all.sh` (tier 1), not `--emit`, because tier 1 is the TEST_SUITE that gates plan close.
- Decided: a fix lands in the script that fails and is recorded under ### Decided with the failing script's name, because later readers need to know which load case broke.

## References

docs/tests/run-all.sh
docs/guides/running-tests.md
docs/plans/54-the-suite-tells-a-real-failure-from-a-busy-machine.md
docs/sprintbias/scripts/polish-lib.sh (`_sb_polish_suite`)
docs/sprintbias/lib.sh (`sprintbias_flaky_bug`)
docs/project.md (## Known edges: SPRINTBIAS_FAST, orphaned test processes)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/flaky-lib.sh (new), docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/help/work.md, docs/tests/test-no-stale-refs.sh, docs/tests/test-proof.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias.local.conf
**Sources:** `docs/guides/running-tests.md` (test ladder and run-all contract), `docs/project.md` (Commands: Test; Known edges)
**Standards:** `docs/guides/running-tests.md` → run-all section (Failed / Flaky verdict, cap, retry guard); `docs/sprintbias/guides/test.md` → Edge cases for any repaired check
**Terms:**
- None.
**Conflicts:**
- Done when asks that no flaky-test bug lands "from either run", but run-all.sh files no bugs; only polish and proof do → the check reads as nothing under "Flaky" plus an unchanged `ls docs/bugs/`.
- "Clean tree" is not defined in running-tests.md → the work reads it as no orphaned test processes and `SPRINTBIAS_FAST` unset, never a git reset, because git state is the person's.
- `help/work.md` and `DOCUMENTATION.md` carry an uncommitted change (bare `work` no longer starts backlog plans, logged in CHANGELOG) that no task in this plan owns, and `test-no-stale-refs.sh` still asserted the old wording → the test follows the new manual line and the help line drops "the sprint", keeping that change as written.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- docs/tests/run-all.sh already caps each script at 400 s, retries up to 5 failures alone, and prints "Failed" and "Flaky" lists; the four member fixes (#789 polish routing, #790 one bug per script, #791 heavy-script limit, #792 order-based timing) are still in backlog, so the two green runs cannot hold yet.
- Bugs 15–21 (the loaded-run flaky bugs) are deleted in the working tree, so docs/bugs/ starts empty for the before/after comparison.

### Remaining work
- Once #789–#792 land, run `bash docs/tests/run-all.sh` twice in a row on a clean tree and confirm both end "All selected scripts green." with no Failed, Flaky or timed-out entries and docs/bugs/ unchanged.
- Fix any remaining failure at its cause, prove the fixed script alone, then repeat both runs from the start.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/run-all.sh` (run 1): 3 failed, alone too. `test-edge-cases.sh`: "no case statement inside $(...) in shipped scripts (expected '', got 'lib.sh:2932')". `test-no-stale-refs.sh`: "DOCUMENTATION.md says: A plan whose members all sit in `backlog/` is one `work` may start", then "\"the sprint\" only in the manual's word list: help/work.md:12". `test-policy.sh`: "lib.sh is 6040 lines, over its cap of 6000".
- `bash docs/tests/run-all.sh` (run 2): green, with `test-proof.sh` under Flaky: "FAIL: two notes on it (got '1', want '2')" in "breaker #585: two tasks flake on the same command at once → one bug".
- `bash docs/tests/run-all.sh` (runs 3 and 4, back to back after the fixes): both exit 0, "Suite: 70 passed, 0 failed (of 70 scripts)", "All selected scripts green.", no rerun, nothing under Failed or Flaky, no time-out (335 s, 360 s); no test process left after either; `ls docs/bugs/` the same (empty) before and after.

## Completed

**Summary**: The full suite now ends green twice in a row: three static checks broken by plan edits are fixed, and a flaky-bug lock race that only showed under load is fixed at its cause.

Tests run: `bash docs/tests/run-all.sh` twice in a row (both green, no Flaky), and each fixed script alone: `test-edge-cases.sh`, `test-no-stale-refs.sh`, `test-policy.sh`, `test-proof.sh`, `test-polish-routing.sh`, `test-docs.sh`, `test-commands.sh`.

### Decided
- Decided: fixed help/work.md said bare `work` "runs only doing/ and next/"; it now says it also runs the backlog/ prerequisites they wait on and starts no plan from backlog/, because work.sh still pulls READY backlog/ prerequisites (sprintbias_pull_backlog_prereqs) and the page's own Dependencies paragraph said so, so the page contradicted itself
- Decided: the flaky-bug code (`sprintbias_flaky_bug`, `sprintbias_flaky_run_bug` and helpers) moves out of lib.sh into `scripts/flaky-lib.sh`, sourced by its only two callers (proof.sh, polish-lib.sh), because #790 took lib.sh to 6040 lines over its 6000 cap (test-policy.sh) and the cap says move code out, never raise it; lib.sh is now 5914.
- Decided: the `"Flaky test: $cmd ("` prefix is set in a variable before the `$(...)` call, because its bare "(" unbalanced the case-in-command-substitution scan in test-edge-cases.sh, which flagged the next line's `case`; the scan stays as written.
- Decided: test-no-stale-refs.sh asserts the manual's new line "A plan in `backlog/` waits for `work plan N`", and help/work.md says "`work` runs only doing/ and next/" in place of "next/ is the sprint", because the uncommitted change to bare `work` (CHANGELOG ### Changed) rewrote both and "the sprint" is kept to the manual's word list.
- Decided: the flaky-bug lock holds its owner's pid; a dead owner's lock is taken at once, a pid-less one after ~10 s as before, and a live owner is waited on up to ~60 s, because under load (test-proof.sh, "two tasks flake on the same command at once") the ~10 s steal took a live holder's lock mid-filing and its final write wiped the waiter's note.
- Decided: run-all.sh, its heavy limit, the 400 s cap and the retry guard stay unchanged, because neither run timed out or crossed the retry guard.
- Decided: help/work.md says bare `work` runs doing/ and next/ plus the backlog/ prerequisites they wait on and starts no plan from backlog/, was "runs only doing/ and next/", because work.sh still pulls READY backlog/ prerequisites (`sprintbias_pull_backlog_prereqs`) and the page's own Dependencies paragraph says so; test-no-stale-refs.sh now checks the two agree.

### Edges found
- concurrency: a lock holder slowed past the steal window by a busy machine loses its lock while still writing; the waiter's appended note is overwritten (test-proof.sh, only in the full suite).
- static scan: an unbalanced "(" inside a quoted string within `$(...)` makes the case-in-`$(...)` guard read past the substitution and flag a later `case`.

### New tests
- test-proof.sh "a flaky lock whose owner is still alive is waited on": guards the lock race above. The live owner releases at 20 s, past the old ~10–15 s steal, and the proof must finish after the release (an order check, not seconds); verified to fail with the old time-only steal. The dead-owner checks guard that a dead pid is never waited on as live, and that the lock is released after.

### Assumptions
- None.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/flaky-lib.sh
- docs/sprintbias/scripts/proof.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/help/work.md
- docs/tests/test-no-stale-refs.sh
- docs/tests/test-proof.sh
- CHANGELOG.md

**Proof**: 2026-12-05 · bash docs/tests/test-proof.sh · pass

**Breaker**: 10 cases tried · polish

**Polished**: 2026-12-05 · 7 fixed · 0 filed

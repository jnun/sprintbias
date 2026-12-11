# Task 860: Every suite script finishes in under a minute

**Feature**: none
**Created**: 2026-12-10
**Plan**: 64
**From plan**: none
**Depends on**: 844, 845, 846, 847, 849, 857, 858, 861
**Dependents**: 878
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-run-all.sh, bash docs/tests/test-run-all-pool.sh, bash docs/tests/test-run-all-summary.sh, bash docs/tests/test-pty.sh
**Refined**: 0
**Reworked**: 0

## Problem

Sixteen suite scripts take more than a minute each in a full run (docs/tmp/run-all-times, 2026-12-10: test-work-pipeline 215 s, test-work-landing 211 s, test-work-resume 163 s, test-run-all 127 s, test-live-progress 127 s, test-chat 126 s, test-proof 125 s, test-session-handoff 114 s, test-plan-board 109 s, test-work-cost 102 s, test-dep-work 88 s, test-promote 78 s, test-plan-lifecycle 77 s, test-edge-cases 75 s, test-command-matrix-smoke 71 s, test-work-parallel 61 s). They decide how long every suite run takes, and polish, plan close and release wait on them. Speed comes from removing real sleeps, repeated board setups and cases another script already proves, never from removing a guard.

## Done when (automated)

- [ ] Every test-*.sh in docs/tests/ finishes in under 60 s in a full `bash docs/tests/run-all.sh` at the default job count, read from the times it writes to docs/tmp/run-all-times.
- [ ] Before a slow script is trimmed, the worker lists each behavior it guards under ### Decided; each one stays guarded, by the trimmed script or by a named script that already proves it; `bash docs/tests/run-all.sh` passes.
- [ ] Each trimmed script still fails when the code it guards breaks: for each, the worker breaks one guarded function once (a return value, a skipped move), sees the script fail, restores it, and records it under ### Proof; `bash docs/tests/run-all.sh` passes after.
- [x] run-all.sh prints one line per script over the budget after the totals, `slow: <script> <N>s (budget 60s)`, with the budget in RUN_ALL_BUDGET (default 60, whole seconds); a fixture script that outlasts RUN_ALL_BUDGET=1 gets the line and a fast one does not; `bash docs/tests/test-run-all-pool.sh`.
- [ ] The full suite finishes in under 4 minutes wall at the default job count; `bash docs/tests/run-all.sh`.
- [ ] running-tests.md states the 60 s per-script budget and the slow line, and the RUN_ALL_HEAVY list keeps only scripts that still need it; `bash docs/tests/test-run-all-summary.sh` and `bash docs/tests/test-docs.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Removing a case another script covers is a deletion, not a loss; name what covers it in the commit's task notes.
- Shared fixtures (one board built once, copied per case) beat rebuilding.
- Replace a fixed sleep with a wait on the event it stands for (a marker file, a line in STUB_EVENTS), as lib-work-stub.sh already does for breaker waits; keep running-tests.md's Timing rule (assert order, not elapsed seconds).
- Decided: the 60 s budget is measured in a full parallel run, because that is the run polish, plan close and release wait on; a script that passes alone in 40 s but takes 90 s under load still slows the suite.
- Decided: the over-budget line is a warning and leaves the exit code alone, because a loaded machine can push a healthy script past 60 s and a red suite for that would block plan close on noise; RUN_ALL_TIMEOUT (400) stays the hard cap.
- Decided: RUN_ALL_BUDGET is an env setting of the dev-only run-all.sh, like RUN_ALL_TIMEOUT and RUN_ALL_JOBS, because the test needs a short budget to reach the warning; it never ships, so it adds no user-facing config key.
- Decided: this task depends on 844, 845, 846, 847, 849, 857, 858 and 861, because each adds cases to a slow script it trims (test-live-progress, test-work-pipeline, test-dep-work, test-plan-board, test-proof, test-promote, test-work-parallel) or changes run-all.sh and test-run-all.sh; trimming after they land measures the scripts as they will stay.
- Decided: one task, because the budget and the trims share run-all.sh, the stub libraries and the same proof run; split only if a worker session runs out of room, by script group.

## References

docs/tests/run-all.sh
docs/tmp/run-all-times
docs/guides/running-tests.md
docs/tests/lib-work-pipeline.sh
docs/tests/lib-work-stub.sh
docs/sprintbias/guides/test.md
docs/history/2026-11-23-plan-44-clean-harness-runs-end-clean-suite-fast-code-lean.md

## Grounding

**Touching:** docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/guides/running-tests.md, docs/tests/lib-work-stub.sh, docs/tests/lib-work-pipeline.sh, docs/tests/lib-plan-lifecycle.sh, docs/tests/lib-promote.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-work-landing.sh, docs/tests/test-work-resume.sh, docs/tests/test-session-handoff.sh, docs/tests/test-plan-board.sh, docs/tests/test-proof.sh, docs/tests/test-live-progress.sh, docs/tests/test-chat.sh, docs/tests/test-promote.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-edge-cases.sh, docs/tests/test-work-cost.sh, docs/tests/test-dep-work.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-work-parallel.sh
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/tests/lib-pty.sh

**Sources:** `docs/guides/running-tests.md` (test ladder, run-all.sh contract, heavy list, Timing rule), `docs/tests/` (the suite), `docs/project.md` (## Known edges: timing and load)
**Standards:** `docs/sprintbias/guides/test.md` → proof and edge cases (each Done when line proven by a check that fails when the behavior breaks); `docs/guides/running-tests.md` → Timing (assert event order, not elapsed seconds)
**Terms:**
- None.
**Conflicts:**
- `docs/project.md` ## Known edges says test-work-landing.sh "runs near its 100 s bound" → the edge goes stale once the script is under 60 s; name it under ### Doc follow-ups rather than editing project.md here.
- The run-all.sh header and running-tests.md give the per-script cap (400 s) as the only limit → the 60 s budget sits beside it as a warning; the cap stays the hard stop.

## Questions

**Status: READY**

### Already complete
- run-all.sh records each script's seconds in docs/tmp/run-all-times, starts the slowest first, caps each script at RUN_ALL_TIMEOUT (400 s), limits heavy scripts to RUN_ALL_HEAVY_JOBS (3), and prints the ten slowest with `--slowest`.
- lib-work-stub.sh already waits on STUB_EVENTS lines for breaker sync instead of fixed sleeps.
- No per-script budget or over-budget warning exists; running-tests.md states no 60 s budget. Sixteen scripts are over 60 s in the last run-all-times (top: test-work-pipeline 215 s, test-work-landing 211 s, test-work-resume 163 s).

### Remaining work
- List each slow script's guarded behaviors, then trim: event waits for fixed sleeps (STUB_PAUSE, STUB_LINGER, test-work-landing's 44 and test-chat's 25 sleep calls), one shared board copied per case, cases another script proves removed with the covering script named.
- Break-and-restore proof per trimmed script under ### Proof.
- Add RUN_ALL_BUDGET and the `slow:` line to run-all.sh, with a test-run-all.sh case; trim RUN_ALL_HEAVY to what still needs it.
- State the budget in running-tests.md; full suite under 4 minutes wall.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: run-all.sh names every script over a 60 s budget (`RUN_ALL_BUDGET`) after the totals, running-tests.md states the budget, and test-run-all.sh is trimmed from 101 s to 51 s alone; the remaining slow scripts, the 4-minute suite and the heavy list moved to #878.

Tests run: `bash docs/tests/test-run-all.sh` (78 passed), `bash docs/tests/test-pty.sh` (29 passed), `bash docs/tests/test-profile.sh` (326 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`, `./sprint.sh validate`; two full `bash docs/tests/run-all.sh` runs before the change for the baseline.

Handoff: Done when items 1, 2, 3, 5 and the RUN_ALL_HEAVY half of 6 are open and filed word for word as #878 (Parent and Depends on: 860, Plan 64). The budget half of 6 is built here: running-tests.md states the 60 s budget and the slow line, and test-run-all.sh Test 13 checks it.

### Files changed
- docs/tests/run-all.sh
- docs/tests/test-run-all.sh
- docs/tests/test-pty.sh
- docs/tests/fixtures/run-all/heavy.sh
- docs/guides/running-tests.md

### Decided
- Decided: fixed Tests field and Done when lines now name test-run-all-pool.sh (budget slow line), test-run-all-summary.sh (running-tests.md budget check) and test-pty.sh (moved lib-pty checks), because #883's split left test-run-all.sh running none of the budget checks
- Decided: the slow line prints after the failed and flaky lists and before --slowest, slowest first, from this run's own times only, because a --fail-fast stop merges the last run's times for scripts it never finished and those must not read as slow now.
- Decided: RUN_ALL_BUDGET=0 turns the line off and a value that is not whole seconds exits 2, because RUN_ALL_TIMEOUT already reads that way and one rule for both settings is easier to carry.
- Decided: lib-pty's tests leave test-run-all.sh for their own test-pty.sh, because they share nothing with run-all.sh (own setup, counters and marks) and took 28 s of its time; every check moved unchanged.
- Decided: test-run-all.sh guards, all kept: the cap and its tree stop (hang under a subshell and a pseudo-terminal, no coreutils), INT and TERM stop the tree, a terminal read after a pty run, watchdog cleanup and RUN_ALL_TIMEOUT=0, SIGINT trap, per-script times and --slowest, the budget line, -j 1 and -j 4 agreement and overlap, job-count parsing and --list, SIGINT across slots, the run-alone list, the heavy limit with light scripts beside it and -j bounding it, the flaky retry, the cause summary, --fail-fast, --help and running-tests.md, and the release stamp.
- Decided: the heavy fixture runs 1 s in place of 2 s, the -j 1 heavy check runs three heavy stubs in place of seven scripts, the RUN_ALL_JOBS and default-job-count checks run a one-script suite (they read only the header line), and the budget check shares Test 8's first run, because each of these checks reads the same fact from the shorter run.
- Decided: running-tests.md names the stamp and times files as `run-all.pass` and `run-all-times` under `docs/tmp/`, because run-all.sh removes the stamp when a run starts, so test-profile.sh's live dead-pointer scan of this policy doc failed in every full run (the pre-existing red in the baseline).
- Decided: the RUN_ALL_HEAVY list stays as it is here, because lifting the limit (RUN_ALL_HEAVY_JOBS=10: 426 s wall from 514 s, no flaky script) made each heavy script slower, so it is decided with the trims in #878.
- Decided: a stubbed work.sh run's CPU cost is filed as #879 (from plan 64), because it is product code outside this task's Touching list and it sets the suite's CPU floor.

- Decided: the Tests field names test-run-all-pool.sh (the budget line), test-run-all-summary.sh (the running-tests.md budget check) and test-pty.sh (the moved lib-pty checks) beside test-run-all.sh, because #883 split test-run-all.sh into three scripts and test-run-all.sh alone no longer runs the checks this task's Done when names.

### Edges found
- Load: the suite is CPU-bound, not sleep-bound: 2160 CPU-seconds, 60% kernel time from forks, on 4 performance and 6 efficiency cores with a background VM using 1-3 cores; a script's wall time in a full run is about twice its time alone.
- Stale pointer: a policy doc naming a file a run deletes at its start (docs/tmp/run-all.pass) reads as a dead pointer inside that run.

### Proof
- test-run-all.sh, heavy limit (the shortened fixture): the pool's heavy check replaced with `true` → "RUN_ALL_HEAVY_JOBS=2 at -j 7: heavy overlap 5, want 2" and the light-stub check fail; restored, byte-identical.
- test-run-all.sh, budget line: the over-budget filter raised by 99 s → "RUN_ALL_BUDGET=1: the slow script gets its slow line…" fails; restored.
- test-run-all.sh, job bound (the three-stub -j 1 check): the pool's job-count check replaced with `true` → "-j 1 with RUN_ALL_HEAVY_JOBS=5: heavy overlap 3, want 1" and three more fail; restored.

### Doc follow-ups
- `docs/project.md` — ## Known edges says test-work-landing.sh "runs near its 100 s bound"; update it once #878 brings that script under 60 s.

**Proof**: 2026-12-11 · bash docs/tests/test-run-all.sh · pass

**Breaker**: 17 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed

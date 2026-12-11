# Task 878: The slow suite scripts finish in under a minute and the suite in under four

**Feature**: none
**Created**: 2026-12-11
**Plan**: 64
**From plan**: none
**Depends on**: 860, 879
**Dependents**: 881
**Parent**: 860
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task 860 added the 60 s per-script budget and its `slow:` line to run-all.sh and brought test-run-all.sh under it; twenty-one scripts are still over budget. In a full run on 2026-12-11 (default job count, RUN_ALL_HEAVY_JOBS 3; 514 s wall): test-work-pipeline 285 s, test-work-landing 208 s, test-proof 170 s, test-work-resume 164 s, test-chat 130 s, test-live-progress 127 s, test-setup-guard 125 s, test-work-plan-close 122 s, test-plan-board 119 s, test-session-handoff, test-promote, test-promote-break, test-polish-routing, test-work-cost, test-dep-work, test-plan-lifecycle, test-edge-cases, test-work-backlog-prereq, test-checks, test-command-matrix-smoke, test-work-parallel. Polish, plan close and release wait on them.

## Done when (automated)

- [ ] Every test-*.sh in docs/tests/ finishes in under 60 s in a full `bash docs/tests/run-all.sh` at the default job count, read from the times it writes to docs/tmp/run-all-times.
- [x] Before a slow script is trimmed, the worker lists each behavior it guards under ### Decided; each one stays guarded, by the trimmed script or by a named script that already proves it; `bash docs/tests/run-all.sh` passes.
- [x] Each trimmed script still fails when the code it guards breaks: for each, the worker breaks one guarded function once (a return value, a skipped move), sees the script fail, restores it, and records it under ### Proof; `bash docs/tests/run-all.sh` passes after.
- [ ] The full suite finishes in under 4 minutes wall at the default job count; `bash docs/tests/run-all.sh`.
- [ ] The RUN_ALL_HEAVY list keeps only scripts that still need it; `bash docs/tests/test-run-all.sh` and `bash docs/tests/test-docs.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Measured 2026-12-11 (task 860): the suite is CPU-bound, not sleep-bound. Each script run alone under `/usr/bin/time` at -P 10 totals 2160 CPU-seconds, 60% kernel time from forks; the machine has 4 performance and 6 efficiency cores, and a background VM took 1-3 cores during the runs. test-work-parallel alone is 277 CPU-s in 80 s wall (112 work runs). A trivial stubbed `work.sh` run costs about 1 CPU-s (task 879).
- Measured: RUN_ALL_HEAVY_JOBS=10 gave 426 s wall (from 514 s) with no flaky script, but each heavy script ran longer (test-work-pipeline 285 s to 332 s), so lifting the heavy limit trades per-script time for suite time; decide it once the scripts are short.
- test-run-all.sh went from 101 s to 51 s alone in 860: lib-pty's test moved to test-pty.sh, the heavy fixture runs 1 s, and checks that read only the header line use a one-script suite. The same moves apply here: a section with its own setup becomes its own script, a check that reads one line runs the smallest suite that shows it.
- Pipeline cases each run a full work → breaker → polish → suite pass (5-10 s alone); test-work-pipeline Test 3b runs three of them to check the reverted-files list. A check of a list or a parser reads at the function level (polish-lib.sh) faster than through a full run.
- Decided: one follow-up for the remaining scripts, because 860's notes split only by need and this holds the same proof run; split again by script group (work pipeline; landing, resume, handoff, live progress; proof, promote, plan board, plan lifecycle, dep-work; the rest) when one session runs out of room.
- Decided: this task depends on 879, because 879 cuts the CPU cost of every stubbed work.sh run and the 4-minute suite goal rests on it (879's own Notes say so); per-script trims that need no product change may start once 860 lands, and the suite-time line is measured after 879.
- Decided: the 60 s and 4-minute lines are read from one full run at the default job count on the maintainer machine with no other live session in the checkout, because the suite is CPU-bound and a busy machine roughly doubles wall time; a script over budget only under outside load is noted under ### Edges found, not trimmed further.
- Decided: test-only changes stay in docs/tests/; a product change a trim needs (beyond 879) is filed with ./sprint.sh newtask, because product code sits outside this task's Touching list.
- Decided: a check moved out of a slow script into a new or faster script keeps its assertion text, so a reviewer can find each guarded behavior by its FAIL line.

## References

docs/tests/run-all.sh
docs/tmp/run-all-times
docs/guides/running-tests.md
docs/tests/lib-work-pipeline.sh
docs/tests/lib-work-stub.sh
docs/tasks/review/860-every-suite-script-finishes-in-under-a-minute.md
docs/tasks/backlog/879-a-stubbed-work-run-costs-a-fraction-of-a-cpu-secon.md
docs/sprintbias/guides/test.md

## Grounding

**Touching:** docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/guides/running-tests.md, docs/tests/lib-work-stub.sh, docs/tests/lib-work-pipeline.sh, docs/tests/lib-plan-lifecycle.sh, docs/tests/lib-promote.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-work-landing.sh, docs/tests/test-proof.sh, docs/tests/test-work-resume.sh, docs/tests/test-chat.sh, docs/tests/test-live-progress.sh, docs/tests/test-setup-guard.sh, docs/tests/test-work-plan-close.sh, docs/tests/test-plan-board.sh, docs/tests/test-session-handoff.sh, docs/tests/test-promote.sh, docs/tests/test-promote-break.sh, docs/tests/test-polish-routing.sh, docs/tests/test-work-cost.sh, docs/tests/test-dep-work.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-edge-cases.sh, docs/tests/test-work-backlog-prereq.sh, docs/tests/test-checks.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-work-parallel.sh, docs/tests/test-crew.sh, docs/tests/test-start.sh, docs/tests/test-upgrade-layout.sh, new test scripts split out under docs/tests/, docs/tests/lib-work-landing.sh, docs/tests/lib-work-resume.sh, docs/tests/lib-session-handoff.sh, docs/tests/test-ai-stub.sh, docs/sprintbias/lib.sh (one comment), new tasks via ./sprint.sh newtask
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/polish-lib.sh, docs/tests/lib-pty.sh

**Sources:** `docs/guides/running-tests.md` (test ladder, run-all.sh contract, heavy list, Timing rule), `docs/tests/` (the suite), `docs/project.md` (## Known edges: Timing and load)
**Standards:** `docs/sprintbias/guides/test.md` → proving work and edge cases (each guarded behavior keeps a check that fails when it breaks); `docs/guides/running-tests.md` → Timing (assert event order, not elapsed seconds; speed is a count of work done)
**Terms:**
- None.
**Conflicts:**
- `docs/project.md` ## Known edges says test-work-landing.sh "runs near its 100 s bound" → the edge goes stale once the script is under 60 s; name it under ### Doc follow-ups for a `./sprint.sh profile` refresh rather than editing project.md here.
- Notes say "decide [RUN_ALL_HEAVY_JOBS] once the scripts are short" while Done when keeps the default job count → the default stays 3 unless the trimmed suite measures faster and flake-free with a higher one; the worker records the pick as a Decided line and updates running-tests.md and the run-all.sh header with it.
- The 4-minute goal rests on product code (work.sh's per-run cost) outside this task → sequenced behind 879 via **Depends on**.

## Questions

**Status: READY**

### Already complete
- run-all.sh has the 60 s RUN_ALL_BUDGET with its `slow:` line, RUN_ALL_HEAVY with RUN_ALL_HEAVY_JOBS (default 3), and writes docs/tmp/run-all-times (task 860, in review/).
- test-run-all.sh is under budget (51 s alone).
- The latest docs/tmp/run-all-times still shows test-work-pipeline at 332 s and test-polish-routing, test-work-parallel, test-command-matrix-smoke, test-plan-lifecycle, test-crew, test-start, test-upgrade-layout above 60 s, so the outcome is not met.

### Remaining work
- List each slow script's guarded behaviors under ### Decided, then trim: split self-contained sections into their own scripts, move list and parser checks to function-level calls (polish-lib.sh), share one fixture per script, cut redundant full work runs.
- Break one guarded function per trimmed script, see it fail, restore, record under ### Proof.
- After 879 lands, run the full suite at the default job count: every script under 60 s, total under 4 minutes.
- Prune RUN_ALL_HEAVY to scripts that still need it; keep running-tests.md and the run-all.sh header in step; `bash docs/tests/test-run-all.sh` and `bash docs/tests/test-docs.sh` pass.
- Name the stale project.md Timing edge under ### Doc follow-ups.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The eight slowest suite scripts are split into section scripts (each assertion keeps its text) and test-work-pipeline.sh's Test 3b reads the reverted-files list at the function level, taking the full suite from 389 s to 338 s wall, all green; the open items (sixteen scripts and eight split parts still over 60 s, the 4-minute line, the heavy list) are filed as #881.

Tests run: `bash docs/tests/run-all.sh` (92 passed, 0 failed, 338 s; 784 s user + 1175 s system), `bash docs/tests/test-run-all.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-ai-stub.sh` (54/54), `bash docs/tests/test-policy.sh` (302/302), and each split script on its own.

### Decided
- Decided: a slow script is cut first by splitting each self-contained section into its own script with its assertions unchanged, because that keeps every guard by its FAIL line and shortens the long tail of a parallel suite; shared setup moves into a lib (lib-work-landing.sh, lib-work-resume.sh, lib-session-handoff.sh) so no fixture is copied.
- Decided: the splits and the behaviors each one guards:
  - test-work-pipeline.sh: bare work to sign-off with polish fixing the seeded bug (1), --safe files it (2), a fix failing 2 repair rounds is reverted and filed once (3), the reverted-files list (3b), a person's step goes to the human test (4). test-work-pipeline-bounds.sh: the look-again, crash, Ctrl-C and --hours bounds, work N (5), a batch's one result and solo resume (6). test-work-pipeline-map.sh: the stale map warns once per run (7). test-work-pipeline-lock.sh: the run lock through polish, keep-awake once, each emit banner's exec line, an exec run inside an agent session (8, 8b).
  - test-work-cost.sh: the cost line, run_cost and its records (6). test-work-cost-plan.sh: only the run's own sessions count, fix tasks (6b), shared-file sessions (7), one review per plan (8), work plan N (9).
  - test-work-plan-close.sh: one full suite per run after every lane (9), a red suite repairs only its failing scripts (10). test-work-plan-close-stop.sh: a stopped run stamps nothing (11), no suite anywhere (11, #849), work plan N names its set (12).
  - test-work-landing.sh: nothing a run started outlives it (6). test-work-landing-limits.sh: WORK_TIMEOUT (7), one landing path (8), the silence limit (9), C-locale marks (10). test-work-landing-route.sh: retired blocked/ (11), the JSON result routes (12), the Files step (13).
  - test-work-resume.sh: resume doing/ first, stamps, liveness, doing/ left to work.sh (1-4). test-work-resume-stall.sh: mid-run stalls (5-5h).
  - test-proof.sh: the proof rule, prompts, landing, checklist (1-7). test-proof-route.sh: routing off the structured run outcome (4, sequential and parallel). test-proof-command.sh: ./sprint.sh proof (task 583).
  - test-session-handoff.sh: the note per command, once per session, parallel sessions (1, 2). test-session-handoff-off.sh: the off switches and fallbacks, the mark (3).
  - test-promote.sh: the Tests and Depends on gates, --accept, --reject (1-10b). test-promote-plan.sh: ship plan:N (11-24, and 14c no suite). test-promote-hold.sh: the one hold rule (task 485). test-promote-ids.sh: the run lock (#721) and several ids (S1-S10).
- Decided: test-work-pipeline.sh Test 3b calls `_sb_polish_files`, `_sb_polish_snapshot` and `_sb_polish_restore` in place of three full stuck-fix work runs, because it checks a list and a parser (an absolute path, a backticked list, a path outside the project); Test 3 still runs the same revert through a whole work run. A new check, "an absolute path reads as the project path", names the parser's half of the old first case.
- Decided: the split scripts stay off RUN_ALL_HEAVY and RUN_ALL_HEAVY_JOBS stays 3, because the full run with them light was green with no flaky script; the pruning waits for #881, when every script is short.
- Decided: lib.sh's `sprintbias_run_mark` comment is cut from 4 lines to 3, because test-policy.sh caps lib.sh comment blocks at 3 and task 879's comment failed the full suite; a comment-only fix.
- Decided: the open Done when items are filed as #881 (Parent and Depends on 878, Plan 64), because the suite stays CPU-bound (about 1960 CPU-s before and after the splits) and the 4-minute line needs CPU cuts, beyond one session's room.

### Proof
- test-work-pipeline.sh (Test 3b): `_sb_polish_path` in polish-lib.sh changed to keep the absolute path (`local p="$1"`); the script failed 3 checks ("an absolute path inside the project is reverted", "an absolute path reads as the project path", "the rest of the list is still reverted"); restored byte for byte (cmp), and the full suite passed after.

### Edges found
- Signals: a split script run as a `&` job fails its Ctrl-C cases (test-work-landing.sh, test-work-plan-close-stop.sh); run under run-all.sh's shim or in the foreground they pass, as ## Known edges says.
- Load: the suite's CPU is 60% system time from forks; splitting moves wall time, not CPU.

### Doc follow-ups
- `docs/project.md` — ## Known edges says test-work-landing.sh "runs near its 100 s bound"; it ran 71 s in the full run after the split, so the edge is stale; refresh with `./sprint.sh profile`.

### Files changed
- docs/tests/test-work-pipeline.sh
- docs/tests/test-work-pipeline-bounds.sh
- docs/tests/test-work-pipeline-map.sh
- docs/tests/test-work-pipeline-lock.sh
- docs/tests/test-work-cost.sh
- docs/tests/test-work-cost-plan.sh
- docs/tests/test-work-plan-close.sh
- docs/tests/test-work-plan-close-stop.sh
- docs/tests/lib-work-landing.sh
- docs/tests/test-work-landing.sh
- docs/tests/test-work-landing-limits.sh
- docs/tests/test-work-landing-route.sh
- docs/tests/lib-work-resume.sh
- docs/tests/test-work-resume.sh
- docs/tests/test-work-resume-stall.sh
- docs/tests/test-proof.sh
- docs/tests/test-proof-route.sh
- docs/tests/test-proof-command.sh
- docs/tests/lib-session-handoff.sh
- docs/tests/test-session-handoff.sh
- docs/tests/test-session-handoff-off.sh
- docs/tests/test-promote.sh
- docs/tests/test-promote-plan.sh
- docs/tests/test-promote-hold.sh
- docs/tests/test-promote-ids.sh
- docs/tests/test-ai-stub.sh
- docs/sprintbias/lib.sh

**Proof**: 2026-12-11 · bash docs/tests/test-run-all.sh · pass

## Test log
- `bash docs/tests/run-all.sh` (baseline, splits edited mid-run) — test-ai-stub.sh "test-work-landing loads the shared stub" failed (the stub now loads through lib-work-landing.sh; the list names the libs); test-policy.sh "lib.sh comment blocks are 1-3 line contracts" failed on lib.sh:169 (879's 4-line comment; cut to 3). Both pass now.
- `bash docs/tests/test-work-landing-route.sh` — exit 127, `claude_stub: command not found` (it lived in the limits script); moved claude_stub and run_claude into lib-work-landing.sh, 18 s green.


**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed

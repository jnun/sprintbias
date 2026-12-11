# Task 858: Polish runs the full suite once per run, at the end

**Feature**: none
**Created**: 2026-12-10
**Plan**: 64
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

Polish runs the full suite for every plan it touches: once before its lanes, again after them, and again after each repair round. A bare `work` polishes every plan waiting for sign-off, so one run on this repo spent hours re-running a 5–10 minute suite across plans 46 and 52–61, most of it re-checking work already built and tested. The test policy is targeted tests while building and the full suite once at plan close and before a release.

## Done when (automated)

- [x] A `work` run runs the full suite once, after every polish lane of every plan in the run has finished; lanes prove their fixes with the touched tasks' targeted Tests; `bash docs/tests/test-work-pipeline.sh` counts one suite run for a run that polishes two plans.
- [x] A red final suite sends only the failing scripts to repair, and a repair round reruns only those scripts, then the suite once at the end; `bash docs/tests/test-work-pipeline.sh`.
- [x] Polish takes only plans with a task this run built; a plan already stamped green whose files are unchanged since the stamp is skipped with one line; a bare `work` with nothing built polishes nothing; `bash docs/tests/test-work-pipeline.sh`.
- [x] The final suite still gates every close: a plan reads green and `ship plan:N` closes it only when a full suite passed on the files as they are now; a change after the green run makes ship run the suite again first; `bash docs/tests/test-plan-board.sh` and `bash docs/tests/test-promote.sh`.
- [x] A run that ends early (time limit, Ctrl-C, crash) leaves its plans not green, never stamped from an earlier run; `bash docs/tests/test-work-pipeline.sh`.
- [x] `help polish` and `help work` describe the single suite run; `bash docs/tests/test-docs.sh`.

## Signoff (human)

## Notes

- Measured on this repo: one suite run 300–590 s wall (75 scripts, 3523 s of script time); a re-polish pass over 11 plans ran for hours.
- `./sprint.sh polish plan:N` run by hand keeps its own suite run before and after.
- Fewer suite runs, same gate: nothing reaches done/ or a release without one green full suite on the current files.
- Decided: the run tells polish to defer its suite through an internal environment variable that pipeline.sh sets (for example `_SPRINTBIAS_POLISH_DEFER_SUITE=1`), not a new `polish` flag, because the deferral belongs to a `work` run and a flag would add command surface (CLAUDE.md lens 2).
- Decided: with the suite deferred, each scope's pass runs its lanes with no opening suite and writes no stamp; pipeline.sh Stage 4 runs `_sb_polish_suite` once after every scope, then writes each polished plan's `docs/tmp/polish-plan-N.pass` (and `polish-tasks.pass`) from that one green run's fingerprint, because the stamp must mean "a full suite passed on these files".
- Decided: a red final suite routes each failing script to the polished task whose files it names (`sprintbias_member_hit`), else to one shared repair; `_sb_polish_repair` reruns only those scripts (`sprintbias_failing_tests`), and the suite runs once more at the end; still red files one task per the existing rule, because it keeps today's 2-round limit and one-task-per-failure rule.
- Decided: "built this run" is a task that reached review/ during this run (read from the run's journals or a list Stage 1–3 keeps); a plan with none is skipped unless its stamp is missing or stale and a member changed this run, because bare `work` re-polishing every waiting plan is the waste this task removes.
- Decided: `ship plan:N` keeps its current gate (`sprintbias_polish_fresh` in ship.sh, else its own polish pass with suite), because it already closes only on a green stamp matching the current files.

## References

docs/sprintbias/scripts/pipeline.sh (Stage 4)
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/polish-lib.sh (suite runs, _sb_polish_repair)
docs/sprintbias/help/polish.md
docs/sprintbias/help/work.md
docs/sprintbias/scripts/ship.sh (the plan-close gate on the polish stamp)
docs/guides/running-tests.md (full suite at plan close and before a release)
docs/sprintbias/guides/test.md

## Grounding

**Touching:** docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/help/polish.md, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/tests/test-work-pipeline.sh, docs/tests/lib-work-stub.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/ship.sh, docs/tests/test-plan-board.sh, docs/tests/test-promote.sh, docs/tests/test-docs.sh
**Sources:** `docs/guides/running-tests.md` (test ladder: targeted tests while building, full suite at plan close and before a release), `docs/sprintbias/help/_registry` (command catalog; no command or flag changes here), `DOCUMENTATION.md` (manual; checked for polish suite wording)
**Standards:** `docs/guides/running-tests.md` → tiers and when the full suite runs; `docs/sprintbias/guides/test.md` → targeted Tests per task; `docs/sprintbias/guides/build.md` → ## Docs in step
**Terms:**
- None.
**Conflicts:**
- `help polish` step 1 and 4 ("The full suite once", "The suite again when the runs changed code") describe per-scope suite runs → a work run defers them to one final run; `polish plan:N` by hand keeps them; help polish and help work are updated to say both.
- Tasks 849, 854 and 859 also change polish-lib.sh (`_sb_polish_suite`, the lane prompt) → no dependency; Touching keeps them in sequence, and this task keeps `_sb_polish_suite` as the one suite runner they build on.

## Questions

**Status: READY**

### Already complete
- `ship plan:N` already closes only on a fresh green stamp (`sprintbias_polish_fresh` in ship.sh) and runs its own polish pass when the stamp is missing or stale; the close-gate outcome needs only its tests kept green.
- `sprintbias_polish_pass` already removes the scope's stamp when it starts and writes it only after a green suite, so an interrupted pass leaves no stamp; pipeline.sh skips Stage 4 once STOP is set.
- Nothing yet for the single run: `sprintbias_polish_pass` (polish-lib.sh) runs `_sb_polish_suite` before its lanes and again after them, and pipeline.sh Stage 4 calls polish.sh once per target, so each plan pays two suite runs plus repair reruns of the full suite (`_sb_polish_repair` gets `sprintbias_suite_cmd`).
- Bare polish (polish.sh "" case) takes every plan reading review with no fresh stamp, whether or not this run built anything in it.

### Remaining work
- Defer the per-scope suite inside a work run; run `_sb_polish_suite` once after all scopes in pipeline.sh Stage 4 and stamp each polished plan from that green run.
- Route a red final suite's failing scripts to repair, rerun only those scripts, then the suite once more.
- Limit Stage 4 to plans and tasks with work built this run; skip a fresh-stamped plan with one line; polish nothing when nothing was built.
- Prove an early stop leaves no stamp; extend `bash docs/tests/test-work-pipeline.sh` to count suite runs (one for two plans) and cover the cases above.
- Update help/polish.md and help/work.md; add a CHANGELOG `### Changed` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A `work` run now runs polish lanes with no suite on only the plans and tasks it built, then runs the full suite once for the whole run, repairs only the failing scripts on red, and stamps each green scope from that one run.

Tests run: `bash docs/tests/test-work-pipeline.sh` (126 passed), `bash docs/tests/test-plan-board.sh` (176 passed), `bash docs/tests/test-promote.sh` (297 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh` (all pass).

New tests in `docs/tests/test-work-pipeline.sh`, each guarding a real failure:
- Test 9: one suite run for a run that polishes plans 1 and 3 and the tasks in no plan, after every lane; every scope stamped fresh (guards: a bare work over plans 46 and 52–61 re-ran a 5–10 minute suite per plan, for hours). Nothing built: nothing polished, no suite. A plan stamped green on unchanged files: skipped with one line.
- Test 10: a red final suite sends only `test-bug.sh` to repair, routed to #101 (its Tests name it); the passing script runs only inside the two suite runs; the repair lands as a Decided line and the plan is stamped. Still red: 2 repair rounds, no suite rerun, one task, no stamp, `## Polish` reads `suite: red`.
- Test 11: Ctrl-C during polish stops before the final suite, and plan 1 is left with no stamp (the earlier one removed).

### Decided
- Decided: fixed the work run's final suite counts a failure as filed already only when its output names a filed file or test by its whole name (lib.sh no longer matches polish-lib.sh), because a finding filed on lib.sh hid an unrelated red script whose output named polish-lib.sh, so that failure got no repair round and no task
- Decided: the work run hands polish `_SPRINTBIAS_POLISH_DEFER_SUITE=<run list file>` and `_SPRINTBIAS_POLISH_BUILT=" <task names> "`; polish.sh reads both once and unsets them, so the lane sessions it starts never inherit them, because a `./sprint.sh polish` an agent runs inside a lane must keep its own suite.
- Decided: each deferred pass appends `KEY|PLAN_FILE|FILED|FILE…` to the run list, and `sprintbias_polish_finish` (polish-lib.sh) runs the suite, repairs and stamps from it, because the stamp must come from the one green run on the files as they are; `|` separates the fields because `read` collapses an empty tab-separated field (the plan of the tasks-in-no-plan scope).
- Decided: "built this run" = a task with a `routed … dest review` event in any of the run's journals, because the journal already records every landing, look-again rounds included.
- Decided: a red final suite whose output names a file or test of a finding polish filed this run is "filed already": no repair and no second task, because of the one-task-per-failure rule (Test 3 and the cost test keep their 2 repair rounds).
- Decided: a repair whose only check is the whole suite (no failing script named, e.g. a custom `TEST_SUITE`) counts green when it passes, with no extra suite run, because that check already was a full suite.
- Decided: in the sign-off list, a plan in review that this run did not polish and has no fresh stamp reads `in review, no green suite on these files yet; ship polishes it first → ./sprint.sh ship plan:N` under Ready, after the green plans, because ship runs its own polish and suite; the old "polish left work open" line stays for plans this run polished.
- Decided: `work plan N` and `work N` follow the same rule as bare `work` (polish only what the run built), because the rule is about wasted suite runs, whatever the scope; `polish plan:N` or `ship plan:N` polish a plan on demand.
- Decided: the test stub's lane now finds the seeded bug by audit (one lane per board; `STUB_LANE_BLIND` turns that off) and `STUB_REPAIR_FIX` makes a repair fix it, because lanes inside a run no longer get a suite failure in their prompt.

### Edges found
- Empty: a run that builds nothing → no polish and no suite (Test 9).
- Again and after: a second run over a plan already stamped green on unchanged files → one skip line (Test 9).
- Half-finished run: Ctrl-C during polish → no stamp, earlier stamp removed (Test 11).
- Malformed data: an empty plan field in the tab-separated run list collapsed under `read` → separator changed to `|` (found by Test 9).
- pipefail: a run with no journal lines matching made the built-list pipeline exit the run silently under `set -e` → each grep guarded (found on the first run).

### Files changed
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/tests/test-work-pipeline.sh
- docs/tests/lib-work-stub.sh
- docs/tests/test-promote.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-work-pipeline.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed

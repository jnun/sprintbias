# Task 894: A proven, complete task held in doing/ lands on the next work

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: 888
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing-route.sh
**Refined**: 0
**Reworked**: 0

## Problem

After `./sprint.sh proof 246` passed (Proof line written, every Done when ticked, ## Completed present), the task stayed in doing/ under `## Outcome: incomplete`, and the next `work plan 6` skipped it ("1 skipped"). The person had to delete the Outcome block and move the file by hand. A task whose file shows finished, proven work should land, whatever an older stamp says.

## Done when (automated)

- [x] `work` (named, plan or queue) lands a doing/ task with ## Completed, every Done when ticked and a passing Proof line to review/, with no session, dropping its ## Outcome stamp, whatever the stamp's Reason. `bash docs/tests/test-work-landing-route.sh` covers stamps reading "run ended with no JSON result", "its **Tests** failed" and "left new files it does not name", once each for a named `work <id>`, a `work plan N` and a queue `work`.
- [x] A doing/ task with an Outcome stamp and no Proof line, or with an unticked Done when item, still resumes in a session as today. `bash docs/tests/test-work-landing-route.sh` (the existing Test 12 "the next work resumes it" case keeps passing, plus one unticked-item case).
- [x] A passing `./sprint.sh proof <id>` on a doing/ task that carries an Outcome stamp, ## Completed and every Done when ticked prints one line naming the command that lands it: `./sprint.sh work <id>`; a proof on a task without a stamp, or in review/, prints no such line. `bash docs/tests/test-proof-command.sh`
- [x] `plan check` names such a task as "proven, held in doing/" with `./sprint.sh work <id>`, in place of reading it abandoned. `bash docs/tests/test-work-landing-route.sh`

## Signoff (human)

## Notes

- Decided: proof itself never moves the file (its contract today); work lands it, because landing runs the steps (Files, New files, Checks) a task must pass.
- Depends on #888 because both edit `_done_in_doing` in work.sh.
- Decided: one shared predicate (a lib.sh helper, e.g. `sprintbias_proven_complete FILE`: ## Completed, no `- [ ]` left in `sprintbias_done_when`, `sprintbias_has_proof`) serves work's doing/ sweeps, proof's hint and plan check's `def_state`, because three readers of one rule must agree.
- Decided: a passing Proof line outranks every Outcome Reason, because the proof re-ran the task's **Tests** after the stamp was written; the Files, New files and Checks steps still run when work lands it.
- Decided: the done-when test for `proof` is `test-proof-command.sh`, because `./sprint.sh proof` is tested there (`test-proof.sh` covers the proof rule and routing).

## References

docs/sprintbias/scripts/work.sh (_done_in_doing, _route_done, _strip_outcome)
docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/lib.sh (sprintbias_has_proof, sprintbias_done_when, sprintbias_outcome_field)
docs/sprintbias/help/proof.md
docs/tests/test-proof-command.sh, docs/tests/lib-proof-command.sh

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/help/proof.md, docs/sprintbias/help/work.md, docs/tests/test-work-landing-route.sh, docs/tests/test-proof-command.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-landing.sh, docs/tests/lib-proof-command.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; `proof` and `plan check` output text), `docs/guides/running-tests.md` (how we prove work), `CHANGELOG.md` (user-facing change log)
**Standards:** `docs/sprintbias/guides/build.md` → ## Session result (a missing result leaves the task in doing/ incomplete; this task adds the proven exception); `docs/sprintbias/guides/doc-style.md` for the printed lines and help text.
**Terms:**
- None.
**Conflicts:**
- Done when named `test-proof.sh` for the proof command, but `./sprint.sh proof` is tested in `test-proof-command.sh` → cite and extend `test-proof-command.sh`.
- `build.md` ## Session result says a worker with no result "stays in doing/ incomplete"; a proven, complete task now lands on the next work → the stamp still goes on at session end; work lands it next run, so the guide stays accurate; add one clause there only if the wording reads otherwise after the change.
- `plan-check.sh` `def_state` reads every doing/ task stamped failed or incomplete as abandoned → a proven, complete one reads "proven, held in doing/" instead.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `_done_in_doing` (work.sh) routes a doing/ task with ## Completed to review/, but excludes Reasons "its **Tests** failed", "no JSON result" and "left new files it does not name" with no regard for a passing Proof line or ticked Done when items; all three sweep sites (queue sweep, prerequisite chain, stall) call it.
- `proof.sh` writes or clears the Proof line and never prints a landing hint.
- `plan-check.sh` `def_state` maps a failed or incomplete doing/ stamp to abandoned.
- No lib.sh helper checks "every Done when ticked"; `sprintbias_done_when` gives the section body.

### Remaining work
- Add the shared proven-complete predicate in lib.sh and let `_done_in_doing` route on it ahead of the Reason exclusions (after #888 lands its own `_done_in_doing` change).
- Print the `./sprint.sh work <id>` hint from proof.sh on the stamped, complete, proven doing/ case; note it in help/proof.md.
- Name the task "proven, held in doing/" with the command in plan check.
- Add the cases to test-work-landing-route.sh and test-proof-command.sh; add a CHANGELOG `### Fixed` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A doing/ task with ## Completed, every Done when ticked and a passing Proof line now lands on the next `work` (named, plan or queue) with no session, whatever its ## Outcome stamp says; `proof` names `./sprint.sh work <id>` for such a task and `plan check` reads it "proven, held in doing/".

Tests run: `bash docs/tests/test-work-landing-route.sh`, `bash docs/tests/test-proof-command.sh`; neighbors whose code this change reads: `test-work-landing.sh`, `test-work-landing-path.sh`, `test-work-landing-attempt.sh`, `test-work-resume.sh`, `test-work-resume-stall.sh`, `test-work-forks.sh`, `test-proof-route.sh`, `test-plan-board*.sh`, `test-plan-lifecycle*.sh`, `test-status-feedback.sh`, `test-commands.sh`, `test-docs.sh`.

### Decided
- Decided: the landing runs through #888's code, not `_route_done`: `_work_task` skips the session for a proven, complete task and the pool runs `_post_land` (Proof, Files, New files, Checks) and `_land_completed`, which drops the stamp, because the Notes' call says the landing steps still run, and a "left new files" stamp must meet the New files step again. `_done_in_doing` keeps its Reason exclusions, so the three doing/ sweeps (queue, prerequisite chain, stall) all reach `_work_task`.
- Decided: one shared predicate, `sprintbias_proven_complete FILE` in lib.sh (## Completed, every Done when ticked via `sprintbias_completed_ticked`, a passing Proof line), serves work, proof and plan check; `_completed_ticked` moved from work.sh to lib.sh as `sprintbias_completed_ticked` and now reads the Done when through `sprintbias_done_when` (legacy heading, comments stripped), because three readers of one rule must agree.
- Decided: a `decision` (or old `blocked`) ## Outcome never counts as proven-complete, because that stamp waits on the person, not on a run.
- Decided: a no-session landing reads as a clean end (`_run_outcome` sees a `.no-session-PID-<log>` marker beside the log, removed at landing), so a failing proof still gets its one repair round and the hold, as #888 built.
- Decided: `named work <id>` on a proven, complete doing/ task prints "complete and proven — landing it with no session", and the queue's resume list tags it the same, because the person should see why no session starts.
- Decided: proof's hint prints only when no live run holds the task (`sprintbias_task_held_live`), so the harness's own Proof step inside `work` prints no hint.
- Decided: plan check reads such a member `defined` (finished, like review/) and drops its "run failed" cause, and its Why line reads "proven, held in doing/: the next work lands it" with `./sprint.sh work <id>`, because nothing failed that the person must clear.
- Decided: `sprintbias_completed_ticked` checks ## Completed with a builtin read before any fork, because `_work_task` now asks it of every task and `test-work-forks.sh` caps the run's process count (316 ≤ 318, as before).

### Edges found
- neighbors: a stamped task with an open Done when item (or no Proof line) still resumes in a session (Test 15, Test 12).
- again: the harness Proof step reruns proof on the landed task; a proof that now fails gets the repair round, then the hold.
- neighbors: proof on a task in review/, unstamped, with an open item, or failing prints no hint.
- process cost: the first predicate version added a `$(…)` per `_run_outcome` and a grep per task (321 > 318); both now run without a fork.
- not mine: `test-proof.sh` "Rule stays short" fails (11 lines > 10) on another change's uncommitted "Rerun one test while fixing with the **Test one:** command" line in `sprintbias_proof_rule` (lib.sh); left to that task.
- environment: `test-work-landing.sh`'s Ctrl-C case fails only when run as a `&` job (agent shell ignores SIGINT); it passes in the foreground.

### New tests (what each guards)
- `test-work-landing-route.sh` Test 15: client task 246 passed proof with every item ticked, yet sat in doing/ under its old ## Outcome stamp and `work plan 6` skipped it; three Reasons × named, plan and queue work; one open item still resumes; plan check names it.
- `test-proof-command.sh` #894 block: nothing named the command that lands a stamped, proven doing/ task; the hint stays off for review/, unstamped, open-item and failing cases.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/sprintbias/scripts/proof.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/help/proof.md
- docs/sprintbias/help/work.md
- docs/tests/test-work-landing-route.sh
- docs/tests/test-proof-command.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-work-landing-route.sh; bash docs/tests/test-proof-command.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed

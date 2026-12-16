# Task 966: work on an unproven task runs its proof first and starts a worker only when the proof fails

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: 959
**Size**: small
**Dependents**: 963
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

A task held in doing/ because its proof failed (`_hold_unproven` in `work.sh`) tells the person `Resume: ./sprint.sh work <id>`. That starts a full worker session, even when the code is finished and the cause was outside it. In mindoverlabs, #222 was held on a missing `SEED_PASSWORD`; once the person set it, `work 222` spent an 18-minute session that only reran the two proof scripts, then the harness ran the same proof again: about 30 minutes of duplicate tests. #959 adds a no-session proof-first re-run in `_work_task`, but only for a hold whose reason carries its `on local setup` marker; a task held after its repair round, or on another task's fix (#963), still starts a session first.

## Done when (automated)

Delivers plan 76's Goal: a held task resumes by proving first and starts a session only if the proof still fails.

- [x] `work` on any task held for failing **Tests** (`_held_for_tests`) whose ## Completed is written runs the harness proof first, with no session, through #959's branch in `_work_task` with its setup-only marker dropped: a pass lands it in review/ and the stub CLI's call count for that id stays unchanged. `bash docs/tests/test-work-landing.sh`
- [x] A proof that still fails on setup holds it again as #959 does; one that fails any other way starts one resume session whose nudge carries the failing command and lines, and the landing proves it once after that session. `bash docs/tests/test-work-landing.sh`
- [x] With proof.sh missing, or a held task with no ## Completed, `work` resumes it with a session as today. `bash docs/tests/test-work-landing.sh`
- [x] The hold's resume line says the proof runs first: `Resume: ./sprint.sh work <id> (proves it first; a session starts only if it still fails)`, and `help/work.md` says the same in one line. `bash docs/tests/test-work-landing.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: proof first, because the hold means the code finished and only the proof failed; a cause outside the code (setup, a stack that was down, another task's fix) is the common way such a hold clears.
- #959 and #963 hold a task on a cause outside its code; this is how that task resumes once the cause is gone.
- Decided: extend #959's branch rather than add a second one, because one proof-first path for every unproven hold keeps the rule in one place; this task drops the marker test and moves the resume line.
- Decided: a non-setup failure goes to the resume session with the failure lines already in hand, not to a fresh repair round, because the hold already spent its one repair round; the session's own landing then proves it once.
- Decided: the proof-first branch also requires `$PROOF_SCRIPT` to exist, because `_proof_step` reads a missing proof.sh as "proof.sh not found" and returns 0, which would land the task unproven; a missing proof.sh falls through to the session as today.
- Decided: a non-setup failure after the proof-first run takes `_proof_step`'s existing repair branch (`_run_task` with `_proof_nudge`, then one more proof), because that is already one resume session whose nudge carries the failing command and lines; no new session path.
- Decided: the doing/ resume listing (work.sh ~line 660, `_oc`) says "held for failing Tests: its proof runs first, with no session" for every such hold, so the listing matches the branch.
- Source: audit of mindoverlabs' live run, 2026-12-14 (SprintBias 0.0.173).

## References

docs/sprintbias/scripts/work.sh (`_work_task`, `_held_for_tests`, `_hold_unproven`, `_done_in_doing`)
docs/sprintbias/lib.sh (`sprintbias_proven_complete`)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/tests/test-work-landing.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/flaky-lib.sh
**Sources:** `docs/sprintbias/help/work.md` (the work command's help; registry in `docs/sprintbias/help/_registry`), `docs/guides/running-tests.md` (how we prove work), `CHANGELOG.md` (user-facing change log)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the resume line and help sentence.
**Terms:**
- None.
**Conflicts:**
- `help/work.md` Proof paragraph says only a setup hold reruns the proof with no session → this task rewrites it to say every held task proves first.
- Known edge (Bash 3.2, `docs/project.md`): run the touched work.sh and test under `/bin/bash`.

## Questions

**Status: READY**

### Already complete
- #959 (done/) built the no-session proof-first branch in `_work_task` (work.sh ~1490), gated on `_held_on_setup`, and the setup-hold message in `_hold_unproven`.
- `_proof_step` (work.sh ~1700) already gives a non-setup failure one repair session with `_proof_nudge` (failing command and lines) and proves once more; a setup failure holds again.
- `_done_in_doing` already sends held-for-Tests tasks to the resume list, not to review/.
- None of this task's widening is in the code: the branch still tests the setup marker, and `_hold_unproven`'s non-setup branch prints plain `Resume: ./sprint.sh work $id`.

### Remaining work
- In `_work_task`, replace the `_held_on_setup` gate with: `_held_for_tests`, `## Completed` present, and `[ -f "$PROOF_SCRIPT" ]`; keep the no-session mark so the landing proves first.
- Update the resume listing `_oc` text (~line 660) to match.
- `_hold_unproven` non-setup branch prints `Resume: ./sprint.sh work <id> (proves it first; a session starts only if it still fails)`.
- `help/work.md` Proof paragraph says the same in one line.
- `test-work-landing.sh`: a non-setup held task whose proof now passes lands with the stub call count unchanged; one still failing gets one session then one proof; missing proof.sh or no ## Completed resumes with a session; the resume line text.
- One `### Changed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `work <id>` on any task held for failing **Tests** with its ## Completed written now proves it first with no session, and starts a session only if the proof still fails off setup.

### Decided
- Decided: `_held_on_setup` is replaced by one `_proof_first FILE` (held for Tests, ## Completed present, no Done when box left open, proof.sh present), used by `_work_task` and the doing/ resume listing, because one test keeps the branch and the listing in step; `_SETUP_WHY` stays for the hold's own message. (Breaker re-decided: added the open-box test, because a session that ended early held with ## Completed but an unfinished Done when landed in review/ with no session once its existing tests passed; an open box now resumes with a session.)
- Decided: `PROOF_SCRIPT` is set once at the top of `work.sh`, beside `_sb_here`, because the resume listing runs before the line that set it; moved, not duplicated.
- Decided: a non-setup failure after the proof-first run uses `_proof_step`'s existing repair branch, as the Notes chose; no new session path.
- Decided: the setup hold keeps its own next line (`./sprint.sh proof <id>`), and only the non-setup hold prints the new resume line, because the setup hold's cause is the person's to clear first.
- Decided: `DOCUMENTATION.md` (the manual, a descriptive source) gains one sentence beside its setup-hold line, because it described the hold and its resume.

### Edges found
- Ordering: `PROOF_SCRIPT` was set after the resume listing ran, so a listing test of proof.sh would read an empty path; moved to the top.
- Missing proof.sh: `_proof_step` reads it as skipped and lands; the gate's `[ -f "$PROOF_SCRIPT" ]` sends it to a session instead (Test 11).
- Again and after: a task held after an early session end (`_fail_unproven`) with ## Completed written but a Done when box open, whose **Tests** now pass, landed in review/ unfinished with no session; `_proof_first` now requires no open box (work.sh:290), guarded in Test 11.

### Checks run
- `/bin/bash docs/tests/test-work-landing.sh`: 123 passed, 0 failed (Test 11 new; Test 10's proof-first line updated).
- With `_proof_first` set back to the setup-only test: Test 11 fails 6 checks.
- `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`: green.

### Tests added
- Test 11 in `docs/tests/test-work-landing.sh` guards that a held task whose non-setup cause cleared lands with no session (call count unchanged), that one still failing gets one resume session with the failing command and lines then one proof, that no ## Completed or a missing proof.sh resumes with a session, and the resume line text.

### Files changed
docs/sprintbias/scripts/work.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-work-landing.sh
CHANGELOG.md


### Rules checked
- Build the smallest change that meets Done when — pass (docs/sprintbias/scripts/work.sh:290, one gate reused by `_work_task` and the listing)
- Record each call as a Decided: line — pass (task ### Decided; gate line re-decided by the breaker)
- Keep each source of truth in step — pass (docs/sprintbias/help/work.md:82, DOCUMENTATION.md:165, CHANGELOG.md:20)
- Each test names the failure it guards and runs without .env/network — pass (docs/tests/test-work-landing.sh:327)
- Each check fails when the behavior breaks — pass (Test 11's open-box case fails 2 checks with the gate reverted)
- Bash 3.2 safe — pass (test-work-landing.sh run under /bin/bash)

**Breaker**: 7 cases tried · 1 fixed · 0 filed · $1.20

**Proof**: 2026-12-15 · bash docs/tests/test-work-landing.sh · pass

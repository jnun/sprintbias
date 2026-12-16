# Task 969: work plan N that starts its own plan runs the plan's test task in the same run

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: 970, 976
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-plan-close.sh
**Refined**: 0
**Reworked**: 0

## Problem

`work plan N` on a plan whose members are in backlog/ starts the plan first (`plan-start.sh`), and plan start adds the plan's test task as its last member. Two lists were read before that and never again: `work.sh` reads `_PLAN_MEMBERS` before it calls `plan-start.sh`, so the run's queue leaves the test task out, and `pipeline.sh` reads `_SCOPE_IDS` at its start, so its look-again round counts the test task out of scope and ends the run. Plan 75's run landed all four members and ended with its test task #962 untouched in next/; plan 74's needed a second `work plan 74` the same way. The person sees a run that looks failed, and the plan's full-suite check waits for another command.

## Done when (automated)

Delivers plan 76's Goal: a plan run runs its test task in the same run that starts the plan.

- [x] `work.sh` reads the plan's members again after plan start, so a run that starts its plan queues the test task with the members it added; the test task runs once every other member lands, alone, as it does when the plan was started first. `bash docs/tests/test-work-plan-close.sh`
- [x] `pipeline.sh`'s look-again round reads the plan's members again each round, so a member a round added (the test task, a follow-on) counts as in scope. `bash docs/tests/test-work-plan-close.sh`
- [x] A re-run, or a plan whose test task already existed before start, queues the test task once: the run holds no duplicate id. `bash docs/tests/test-work-plan-close.sh`
- [x] A case where `work plan N` starts a plan of two backlog members ends with both members and the test task in review/ in one run. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: read the member list again at the two places that cache it, rather than run plan start earlier, because plan start is where the test task is born and both callers already hold the plan file.
- Source: plan 75's run, 2026-12-14: `run` event `count=4` for a five-member plan; the run ended two seconds after the last member landed.
- Decided: `_STALL_SCOPE` (work.sh) takes the re-read list too, because it is built from `_PLAN_MEMBERS` after plan start and should watch the test task like any member.
- Known edges this touches: Bash 3.2 (run the touched scripts and the test under `/bin/bash`); emit mode exits right after plan start, so the re-read applies to headless runs only.

## References

docs/sprintbias/scripts/work.sh (`_PLAN_MEMBERS`, the plan-start call before `_queue_files`)
docs/sprintbias/scripts/pipeline.sh (`_SCOPE_IDS`, `_in_scope`, `_workable`, the look-again loop)
docs/sprintbias/scripts/plan-start.sh (adds the test task)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/tests/test-work-plan-close.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work-lib.sh, docs/tests/lib-work-pipeline.sh

**Sources:** `docs/guides/running-tests.md` (how the change is proven), `CONTRIBUTING.md` (change steps; CHANGELOG bullet under ## Unreleased)
**Standards:** `CLAUDE.md` → ## How we work (Simplify: fewest parts, one way to do each thing), for re-reading the list at its two caches rather than moving plan start.
**Terms:**
- None.
**Conflicts:**
- None found.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `work.sh` sets `_PLAN_MEMBERS` once (line ~403), before the `plan-start.sh` call (~418), and never reads it again; `_queue_files` and `_STALL_SCOPE` use the stale list.
- `pipeline.sh` sets `_SCOPE_IDS` once at start (~75); `_in_scope` and `_workable` use it each look-again round, so the new test task counts as out of scope and the loop breaks.
- `plan-start.sh` adds the test task through `sprintbias_plan_ensure_test_task` (~709), which is the only place it is created.
- `test-work-plan-close.sh` Test 12 starts the plan first (`plan start 1`), so no case covers `work plan N` starting it.

### Remaining work
- `work.sh`: after a real (non-emit) `plan-start.sh` call, set `_PLAN_MEMBERS` again from `sprintbias_plan_member_ids`.
- `pipeline.sh`: re-read `_SCOPE_IDS` from the plan file after each round's `work.sh` returns, before `_workable` decides on a look-again round, when `SCOPE_PLAN` is set.
- `test-work-plan-close.sh`: a new case where `work plan N` on two backlog members ends with both members and the test task in review/ in one run, plus a re-run/pre-existing test task case that shows one queue entry per id.
- One CHANGELOG `### Fixed` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `work plan N` reads the plan's members again after it starts the plan, and the run's look-again round reads them again each round, so the test task plan start adds runs in the same run.

### Decided
- Decided: `work.sh` sets `_PLAN_MEMBERS` again right after a headless `plan-start.sh` call, so `_queue_files` and `_STALL_SCOPE` (built later from it) both hold the test task, because those are the list's only readers and the emit branch exits before it.
- Decided: `pipeline.sh` reads the plan through one `_scope_plan_read` helper, at start and after each scored round before `_workable`, because one reader keeps the start and the look-again round from drifting; a plan that vanished mid-run keeps the last list.
- Decided: no dedupe step, because the queue is built from next/ files filtered by membership, so an id listed twice still queues once; the test proves one `task_started` per id.

### Edges found
- Bash 3.2: the touched scripts and test run under `/bin/bash` 3.2.57.
- Each fix alone makes the one-run case pass (work.sh queues the test task in round 1; without it, the pipeline's re-read picks it up in round 2), so Test 15 guards the pair; with both reverted, it fails 2 checks.

### Checks run
- `/bin/bash docs/tests/test-work-plan-close.sh`: 141 passed, 0 failed (Test 15 new).
- With both fixes reverted in place: Test 15 fails 2 checks (test task not in review/, not run with no session).

### Tests added
- Test 15 in `docs/tests/test-work-plan-close.sh` guards that `work plan N` starting its own plan lands both backlog members and the test task in review/ in one run, and that a re-read list (or a test task made before start) starts each id once.

### Files changed
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/pipeline.sh
docs/tests/test-work-plan-close.sh
CHANGELOG.md

### Rules checked
- Bash 3.2 safe, touched scripts run under /bin/bash — pass (docs/tests/test-work-plan-close.sh:350, 141 passed under /bin/bash 3.2.57)
- A new test runs in seconds and drives one command — pass (docs/tests/test-work-plan-close.sh:362; whole script 23s, 20s CPU, under the 60s budget)
- Each test case names the failure it guards — pass (docs/tests/test-work-plan-close.sh:365, :373)
- Each test sets up its own data in a sandbox — pass (docs/tests/test-work-plan-close.sh:352)
- User-facing change logged under ## Unreleased — pass (CHANGELOG.md:25)

**Breaker**: 11 cases tried · 0 fixed · 0 filed · $0.89
- Cases: `work plan:2`, `work plan 2 --steady`, `--jobs 1`, `--jobs 3` (each lands #301, #302 and the test task in review/, each started once); a second `work plan 2` after it (no re-run, sign-off names ship plan:2); emit mode (stops after plan start, as before); `--dry-run` (moves nothing); a red full suite (the fix task joins in round 2 through the re-read scope); a member whose readiness check runs in plan start; a test task made before start (Test 15); the task's test under /bin/bash.

**Proof**: 2026-12-15 · bash docs/tests/test-work-plan-close.sh · pass

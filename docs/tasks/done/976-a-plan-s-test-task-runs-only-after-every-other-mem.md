# Task 976: A plan's test task runs only after every other member, a follow-on that joined mid-run included, has landed

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: 969
**Dependents**: 971
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-plan-close.sh
**Refined**: 0
**Reworked**: 0

## Problem

A plan's test task proves the whole plan, so it must run after every other member lands. It waits on its **Depends on** ids and runs alone (`_alone_hold` in `work-lib.sh`), but a member that joins mid-run is not one of its Depends on ids: a follow-on (`_take_follow_ons`) or a fix's follow-on. In plan 75's run, #973 (a follow-on of fix #972) joined while the test task #962 waited, and #962's second pass started with #973 unbuilt in next/. That pass failed for other reasons, so a third pass covered #973; had it passed, plan 75 would have signed off with #973's change untested.

## Done when (automated)

Delivers plan 76's Goal: the test task runs once, after every member has landed.

- [x] The test task launches only when every other member of its plan is in review/ with a Proof line or in done/, read from the plan's member list at launch time, so a member added during the run holds it. `bash docs/tests/test-work-plan-close.sh`
- [x] A case where a follow-on joins the plan while the test task waits shows the follow-on built and landed before the test task's pass starts. `bash docs/tests/test-work-plan-close.sh`
- [x] `plan check` and the run's wait line name the unlanded member the test task waits on. `bash docs/tests/test-work-plan-close.sh`
- [x] A member id with no task file holds the test task, and the wait line names it as missing; the run ends on that line with the test task in next/, never running the plan's tests over the gap. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: read the plan's members when the test task is about to launch, rather than add each joiner to its **Depends on**, because joiners come from several paths (follow-ons, fix tasks) and the member list is the one place they all land.
- Depends on #969, which makes the run read the member list again after plan start; this task reads it again at the test task's launch.
- Source: plan 75's run, 2026-12-14 (`docs/tmp/work-plan-75-exec.out`).
- Decided: the hold lives beside `_alone_hold` in `_try_launch` (work.sh), read from `sprintbias_plan_member_ids` on the plan file each time the test task is the candidate, because that is the one point every launch passes and the list is cheap to read.
- Decided: a member counts as landed by `sprintbias_dep_landed`, so person work never holds the test task and a rejected original holds it until its fixes land, because that is the one landed rule the run already uses.
- Decided: a member id with no task file holds, unlike `sprintbias_unmet_deps` (which reads a missing id as archived), because a plan member's file is never archived while its plan is open and testing over the gap signs off unbuilt work.
- Decided: `plan check` names the same members by refreshing the test task's **Depends on** (`_sprintbias_plan_test_deps` in signoff-lib.sh), keeping a member with no file in it so the report names it missing, because plan check already keeps that line in step and one list serves both.
- Decided: the run ends on the wait line when nothing else can launch, leaving the test task in next/, because the pool already ends that way on an unmet dependency.
- Known edges this touches: Bash 3.2 (run work.sh, work-lib.sh and the test under `/bin/bash`); Performance (keep the member read in bash, one read per launch pass, not a grep per member).

## References

docs/sprintbias/scripts/work-lib.sh (`_alone_hold`, `_take_follow_ons`)
docs/sprintbias/scripts/work.sh (the pool's launch loop)
docs/sprintbias/lib.sh (`sprintbias_plan_member_ids`, `sprintbias_dep_landed`)

## Grounding

**Touching:** docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/tests/test-work-plan-close.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/plan-check.sh, docs/tests/lib-work-pipeline.sh

**Sources:** `docs/guides/running-tests.md` (how the change is proven), `CONTRIBUTING.md` (change steps; CHANGELOG bullet under ## Unreleased), `docs/project.md` ## Known edges (Bash 3.2, Performance)
**Standards:** `CLAUDE.md` → ## How we work (Simplify: fewest parts, one way to do each thing), for reading the member list at launch rather than writing each joiner into **Depends on**; `docs/sprintbias/guides/test.md` → ## Edge cases, for the joiner and missing-member cases.
**Terms:**
- None.
**Conflicts:**
- `sprintbias_unmet_deps` and `_sprintbias_plan_test_deps` read a member with no task file as landed or skip it; Done when holds the test task on it → the test-task hold treats a missing member as unlanded; the shared `sprintbias_unmet_deps` rule stays as it is for other tasks.

## Questions

**Status: READY**

### Already complete
- `_alone_hold` (work-lib.sh) runs the test task alone once running jobs finish, and holds others while it runs.
- `_take_follow_ons` (work-lib.sh) adds a same-plan follow-on to the plan's member list (`sprintbias_plan_add_member`), `_PLAN_MEMBERS` and the pool, so the member list already carries every joiner.
- `sprintbias_plan_ensure_test_task` / `_sprintbias_plan_test_deps` (signoff-lib.sh) write the test task's **Depends on** from the members, but only at plan start or `plan check`; nothing re-reads it at launch, so a mid-run joiner is not held on. A member with no file is skipped there.
- `test-work-plan-close.sh` Test 12 covers the test task running after its Depends on members; no case covers a joiner or a missing member.

### Remaining work
- At launch, hold the plan's test task until every other member (read from the plan file then) passes `sprintbias_dep_landed`; a member with no file holds it too.
- Print one wait line naming the unlanded or missing members, once per change; the run ends there with the test task in next/ when nothing else can launch.
- `plan check` names the same members (keep a missing member in the test task's **Depends on**, named missing).
- Add cases to `test-work-plan-close.sh`: a follow-on that joins while the test task waits lands first; a missing member holds the test task and is named; plan check names the unlanded member. Run under `/bin/bash`.
- One CHANGELOG bullet under ## Unreleased / ### Fixed.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: A plan's test task now launches only when every other member on the plan's member list (read at launch) has landed, so a mid-run follow-on lands first and a member with no task file holds it, named in the run's wait line and in `plan check`.

### Decided
- Decided: read the plan's members when the test task is about to launch, rather than add each joiner to its **Depends on**, because joiners come from several paths and the member list is the one place they all land.
- Decided: the hold is `_plan_test_hold` beside `_alone_hold` (work-lib.sh), called in `_try_launch` before it, because every launch passes there.
- Decided: one shared helper, `sprintbias_plan_test_waits` (lib.sh), lists the unlanded members by `sprintbias_dep_landed` (person work never holds; a missing file holds), so the run and `plan check` (`sprintbias_member_why`) read the same rule; it reads the plan once with `_sprintbias_plan_read`, no grep per member.
- Decided: the wait line reuses `sprintbias_dep_list`, so a missing member reads `#N (missing/)` as `plan check` already writes it, because one format reads the same in both places.
- Decided: the hold does not set `_HELD_OUT`, so a run with nothing else to launch ends on the wait line with the test task in next/, because a member in the run keeps the run polling by itself and a missing one never lands.
- Decided: `_sprintbias_plan_test_deps` keeps a member with no task file in the test task's **Depends on**, because plan check keeps that line in step and it names the gap.

### Edges found
- Missing member: a member id with no task file read as archived (`sprintbias_unmet_deps`) and was dropped from the test task's Depends on; now it holds the test task.
- Mid-run joiner: with both planned members landed, the test task's index came before the appended follow-on, so it launched first (reproduced: with the hold removed, the new case fails, 450 started after the test task).
- Bash 3.2: the script and test run under `/bin/bash`.
- Neighbors: a run that ended with the test task held by the member hold listed it at the close as "launch cap reached. Run again to continue." (rerunning never helps a missing member); `_report_held` (work.sh) now lists it on hold with the members it needs. Fixed by the breaker; Test 16 guards it.

### Checks run
- `/bin/bash docs/tests/test-work-plan-close.sh` — 151 passed, 0 failed. With the hold disabled, 4 of the new checks fail (proves the cases guard the fix).
- `/bin/bash docs/tests/test-commands.sh` — every command fully surfaced.

### Tests added (test-work-plan-close.sh Test 16)
- A follow-on filed by #101's worker joins the plan and starts before the test task's pass — guards a plan signing off with a joiner's change untested.
- `plan check` names the unlanded members the test task waits on, a missing one as missing — guards a report that shows the test task ready over unbuilt or gone members.
- A missing member holds the test task, named in the run's wait line; the test task stays in next/ and never starts — guards the plan's tests running over the gap.

### Overlap
- #968 also touches work.sh and lib.sh; this task added one line in `_try_launch` and two functions/one block in lib.sh (`sprintbias_plan_test_waits`, `sprintbias_member_why`'s next branch), none in #968's journal code.

### Rules checked
- Each Done when line proven by a fast targeted check — pass (docs/tests/test-work-plan-close.sh:387)
- Each check fails when its behavior breaks — pass (docs/tests/test-work-plan-close.sh:425; the hold removed fails 4 checks, the close fix removed fails 2)
- Each test case names the failure it guards — pass (docs/tests/test-work-plan-close.sh:429)
- `plan start`'s test task runs after every member lands — pass (docs/sprintbias/scripts/work-lib.sh:1047)
- Scratch and probes go in docs/tmp/scratch/ — pass (docs/tmp/scratch/break-976/probe1.sh)
- Each Decided: line holds up against the sources of truth — pass (docs/sprintbias/lib.sh:3310)

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work-lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/signoff-lib.sh
docs/tests/test-work-plan-close.sh
CHANGELOG.md

**Proof**: 2026-12-15 · bash docs/tests/test-work-plan-close.sh · pass

**Breaker**: 7 cases tried · 1 fixed · 0 filed · $0.95

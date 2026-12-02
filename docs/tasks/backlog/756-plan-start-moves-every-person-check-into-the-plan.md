# Task 756: Plan start moves every person check into the plan's one human test and names the person's steps up front

**Feature**: none
**Created**: 2026-12-01
**Plan**: none
**From plan**: none
**Depends on**: #747
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-human-test.sh docs/tests/test-person-only.sh docs/tests/test-plan-lifecycle.sh docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

A plan should run start to finish with no person in the loop, then hand the person one task at the end. Today `plan start` copies each member's `## Signoff (human)` checks into the plan's human test but leaves them in the members too, so the same check lives in two places. The framework then has to keep the copies in step: the reword-and-swap logic in `_sprintbias_human_test_refresh`, which 747 makes git-free. Person-only tasks, the steps that unblock the plan (configure a service, sign in to a store console), are reported only as a count ("N yours"), so the person doesn't learn what they must do until the end. Moving each check into the one human test, and naming each person step when the plan starts, gives agents a run with no person steps and gives the person one clear list: do these steps, then run the test and close the plan.

## Done when (automated)

- [ ] `plan start N` moves every member's `## Signoff (human)` check into the plan's human test, tagged `#ID:`, and leaves the member's section empty; the plan file's own Signoff checks move the same way (`bash docs/tests/test-human-test.sh`)
- [ ] A check added to a member later (by polish, a worker or a person) moves on the next refresh: `plan start`, `work plan N`, `plan check N`; a check already in the human test is not added twice (`bash docs/tests/test-human-test.sh`, `bash docs/tests/test-work-pipeline.sh`)
- [ ] With nothing left to keep in step, the human test's reword-and-swap logic is gone: the refresh only appends, never reorders or drops a line, and a line the person edited stays as they wrote it (`bash docs/tests/test-human-test.sh`)
- [ ] `#ID assumed:` lines are still copied from a member's `### Assumptions` and the member keeps them, because they are the worker's record (`bash docs/tests/test-human-test.sh`)
- [ ] A member that is a person-only task (**Owner**: human, no `## Results`) is named one line each when `plan start` ends, before the human-test line: `You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID`; `plan check N` lists the same lines while they are open (`bash docs/tests/test-person-only.sh`, `bash docs/tests/test-plan-lifecycle.sh`)
- [ ] No agent step waits on a person-only task or the human test, unless the task carries `**Safety hold**:` (unchanged; `bash docs/tests/test-person-only.sh`)
- [ ] `ai/task-creation.md`'s Signoff (human) row and `help/plan.md` say a plan moves its checks into the one human test, and the manual's **human test** glossary line says the same; `CHANGELOG.md` has a `### Changed` bullet (`bash docs/tests/test-docs.sh`)

## Signoff (human)

## Notes

- Decided: checks move out of the members rather than being copied, because one home for each check removes the sync logic and leaves agent work with no person steps.
- Decided: the move happens at `plan start` and on every later refresh, because polish and workers can add checks after the start (polish adds a person-only step to the task's Signoff (human)).
- Decided: assumption lines are copied, not moved, because `### Assumptions` is part of the worker's `## Completed` record.
- Decided: the bias toward automation stays where it is: the readiness check already moves anything a test or command can prove into Done when (`gate-lib.sh` ~187), and gathering runs after it, so only checks that need a person reach the human test.
- Consequence: after `plan start`, a plan member's `## Signoff (human)` checks live only in the plan's human test, was a copy kept in each member as well, because each check has one home.
- Consequence: `plan start` names each person-only step ("You need to do #ID … before plan N can close"), was a count ("N yours"), because the person should learn of a blocking step when the plan starts, not at the end.
- Depends on #747 because 747 rewrites the same refresh code (`lib.sh` ~4840–4940) to drop its `git log` read; this task then deletes the swap 747 leaves.

## References

- docs/sprintbias/lib.sh: `sprintbias_plan_human_checks` ~4719, `_sprintbias_human_test_refresh` ~4844, `sprintbias_plan_ensure_human_test` ~4973
- docs/sprintbias/scripts/plan-start.sh ~505–530 (the "N yours" line and the human-test line)
- docs/sprintbias/scripts/plan-check.sh (close steps)
- docs/sprintbias/scripts/polish-lib.sh `_sb_polish_signoff` (adds a person step to a member's Signoff)
- DOCUMENTATION.md glossary: **human test**, **person-only task**

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

<!-- sb:hint
AI: task-writing guidance is in docs/sprintbias/ai/task-creation.md
-->

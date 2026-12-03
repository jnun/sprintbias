# Task 756: Plan start moves every person check into the plan's one human test and names the person's steps up front

**Feature**: none
**Created**: 2026-12-01
**Plan**: 52
**From plan**: none
**Depends on**: 738
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-human-test.sh docs/tests/test-person-only.sh docs/tests/test-plan-lifecycle.sh docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

A plan should run start to finish with no person in the loop. The person then gets one task at the end: the human test. Today `plan start` copies each member's human checks into that test and leaves them in the member too. The framework then keeps two copies in step, and agents still see person steps in their tasks. Person-only tasks that unblock the plan show only as a count, so the person learns what to do too late. Each check needs one home, and the person needs their steps named up front.

## Done when (automated)

- [ ] `plan start` moves every member's `## Signoff (human)` checks into the plan's human test, tagged `#ID:`. The member's section is left empty. The plan file's own checks move the same way. `bash docs/tests/test-human-test.sh`
- [ ] A check added to a member later moves on the next refresh (`plan start`, `work plan:N`, `plan check N`). A check already in the human test is not added again. `bash docs/tests/test-human-test.sh`, `bash docs/tests/test-work-pipeline.sh`
- [ ] The refresh only appends. A line the person edited stays as they wrote it. The code that kept two copies in step is gone. `bash docs/tests/test-human-test.sh`
- [ ] `#ID assumed:` lines are copied from a member's `### Assumptions`, and the member keeps them. `bash docs/tests/test-human-test.sh`
- [ ] When `plan start` ends, it names each person-only task in one line: `You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID`. `plan check N` lists the same lines while they are open. `bash docs/tests/test-person-only.sh`, `bash docs/tests/test-plan-lifecycle.sh`
- [ ] Agents never wait on a person-only task or the human test, unless the task carries `**Safety hold**:`. `bash docs/tests/test-person-only.sh`
- [ ] The task guide, `help/plan.md` and the manual's **human test** glossary line say a plan moves its checks into the one human test. `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: checks move out of the members, because one home per check removes the sync code and leaves agent work free of person steps.
- Decided: `plan start` does the move, not `plan think`, because every plan runs `plan start` and `plan think` is optional; the move is a shell edit with no AI pass.
- Decided: the move repeats on every refresh, because polish and workers can add checks after the start.
- Decided: assumption lines are copied, not moved, because they belong to the worker's record.
- Decided: only checks that need a person reach the human test, because the readiness check already moves anything a test can prove into Done when.
- Consequence: after `plan start`, a member's human checks live only in the plan's human test, was a copy in each member as well, because each check has one home.
- Consequence: `plan start` names each person-only step, was a count ("N yours"), because the person should learn of a blocking step at the start.

## References

- docs/sprintbias/lib.sh: `sprintbias_plan_human_checks`, `_sprintbias_human_test_refresh`, `sprintbias_plan_ensure_human_test`
- docs/sprintbias/scripts/plan-start.sh (the "N yours" line and the human-test line)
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

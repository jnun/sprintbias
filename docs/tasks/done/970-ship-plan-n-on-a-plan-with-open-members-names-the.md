# Task 970: ship plan:N on a plan with open members names the command that lands them

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: 969
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-promote-plan.sh, bash docs/tests/test-promote-plan-members.sh
**Refined**: 0
**Reworked**: 0

## Problem

`ship plan:N` on a plan that is not in review lists what is open and ends with `Re-run once they land: ./sprint.sh ship plan:N` (ship.sh, the not-review branch). It never names the command that lands them. After plan 75's run, its test task #962 sat in next/; the person ran `ship plan:75`, was told to run `ship plan:75` again, and had to know that `work plan 75` is the step between.

## Done when (automated)

Delivers plan 76's Goal: `ship plan:N` names the command that lands what is open.

- [x] When an open member is agent work (in backlog/, next/ or doing/, not a person's task), the message's last line is `Next: ./sprint.sh work plan N, then ./sprint.sh ship plan:N`. `bash docs/tests/test-promote-plan.sh`
- [x] When only person work, held members or unproven members are open, the line names their own step as today (the held label, the Proof line, the person's task), and `ship plan:N` stays the rerun. `bash docs/tests/test-promote-plan.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: depends on #969, because `work plan N` lands the test task in the same run only once #969 makes the run read the members again after plan start.
- Decided: name `work plan N` because it lands every open agent member, the test task included, and starts the plan when members are still in backlog/.
- Decided: an open fix task (`fix #N for #M  open`) counts as agent work, because the fix pass files it into the plan and `work plan N` lands it with the members.
- Decided: a missing member keeps the plain rerun line, because no command lands a task with no file.
- Decided: the new line replaces `Re-run once they land: ./sprint.sh ship plan:N` only when agent work is open, and `Nothing ran and nothing moved.` stays on the line above it, because the person reads first that nothing changed, then the one next step.
- Decided: `help/ship.md` step 1 names the `work plan N` next step in the same change, because the help page is the command's surface (CONTRIBUTING.md step 3).
- Source: plan 75's sign-off attempt, 2026-12-14.

## References

docs/sprintbias/scripts/ship.sh (`ship plan:N`, the branch for a plan that is not review)
docs/sprintbias/lib.sh (`sprintbias_member_standing`)

## Grounding

**Touching:** docs/sprintbias/scripts/ship.sh, docs/sprintbias/help/ship.md, docs/tests/test-promote-plan.sh, docs/tests/test-promote-plan-members.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-promote.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; `help/ship.md` is ship's page), `CONTRIBUTING.md` (change steps: surfaces in step, CHANGELOG bullet), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `CLAUDE.md` → ## Guiding principles (4. Instruct positively: name the next command as the rule); `docs/sprintbias/guides/build.md` → ## Docs in step
**Terms:**
- None.
**Conflicts:**
- `help/ship.md` step 1 says ship names what is open "then stops" and names no next command → the work adds the `work plan N` next step there.
- The Done when names `Next: ./sprint.sh work plan N, then ./sprint.sh ship plan:N`; today's line is `Re-run once they land:` → the new line replaces it only when agent work is open; Test 11 still passes on its existing asserts.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `ship.sh` not-review branch (≈ lines 786–813) lists open, held, unproven, missing members and open fixes, then always ends `Re-run once they land:  ./sprint.sh ship plan:N`.
- `sprintbias_member_standing` (lib.sh) already sorts members into open / held / unproven / human / landed / missing, so the branch can tell agent work from the rest.
- `test-promote-plan.sh` Test 11 covers a member open in doing/ but asserts no next-step line.

### Remaining work
- In the not-review branch, note when any member reads `open` or any fix task is open; then end with `Next: ./sprint.sh work plan N, then ./sprint.sh ship plan:N`.
- Otherwise (only held, unproven, human or missing) keep the rerun line `./sprint.sh ship plan:N`.
- Add asserts to `docs/tests/test-promote-plan.sh`: Test 11 (member in doing/) gets the `Next: ./sprint.sh work plan 90, then ./sprint.sh ship plan:90` last line; a new case with only an unproven member keeps `Re-run once they land:  ./sprint.sh ship plan:90` and no `work plan`.
- Update `docs/sprintbias/help/ship.md` step 1 and add a `### Changed` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `ship plan:N` on a plan that is not review now ends with `Next: ./sprint.sh work plan N, then ./sprint.sh ship plan:N` when a member or fix task waits in backlog/, next/ or doing/, and keeps the plain `ship plan:N` rerun line otherwise.

### Files changed
docs/sprintbias/scripts/ship.sh
docs/sprintbias/help/ship.md
docs/tests/test-promote-plan.sh
docs/tests/test-promote-plan-members.sh
CHANGELOG.md

### Decided
- Decided: the not-review branch sets one flag (`AGENT_WORK`) for any member reading `open` and any open fix in backlog/, next/ or doing/, because `sprintbias_member_standing` already sorts the rest (held, unproven, human, missing) and the flag needs no second pass.
- Decided: an open fix task counts only in backlog/, next/ or doing/ and when it is not a person's task (**Owner**: human), because a fix elsewhere, or one `work` skips, is not one `work plan N` lands. (Breaker changed: the line counted every fix in those folders, so a person's fix got the `work plan N` step.)
- Decided: `Nothing ran and nothing moved.` stays on its own line above `Next: …`, so the `Next:` line is the message's last line (task ## Notes).
- Decided: the open-fix case is asserted in `test-promote-plan-members.sh` Test 15, beside the existing open-fix fixture, because that file already builds one; a second fixture in `test-promote-plan.sh` would duplicate it.
- Decided: a plan member in blocked/ is out of scope, because it reads `missing` today (the task lookup skips blocked/) and so already keeps the plain rerun line; filed as #985.

### Tests
- `bash docs/tests/test-promote-plan.sh`: 48 passed, 0 failed. Test 11 now asserts the `Next: ./sprint.sh work plan 90, then ./sprint.sh ship plan:90` last line (guards: ship plan:N said to re-run itself without naming work plan N); Test 11b (only an unproven member) keeps the rerun line and names no `work plan` (guards: a Proof-line-only member pointed at work plan N); Test 11c (a member in blocked/) keeps the rerun line (guards: a member work skips got the work plan step).
- `bash docs/tests/test-promote-plan-members.sh`: 40 passed, 0 failed; Test 15 asserts the open fix names `work plan 90` (guards: an open fix task counts as agent work), and that a person's open fix keeps the rerun line and names no `work plan` (guards: breaker #970, work skips **Owner**: human tasks).
- `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`: pass.

### Edges found
- lookup: a task in docs/tasks/blocked/ reads `missing — no task file` in `ship plan:N`, because `_sprintbias_locate_scan` walks only backlog, next, doing, review and done; filed as #985.
- Neighbors: a fix task with **Owner**: human in backlog/ made `ship plan:N` end with `Next: ./sprint.sh work plan N, …`, but `work` skips a person's task, so the step never lands it; fixed in ship.sh (the fix loop checks `sprintbias_is_human_task`), guarded in `test-promote-plan-members.sh` Test 15.

### Rules checked
- Prove each Done when line with the fewest, fastest checks — pass (docs/tests/test-promote-plan.sh:39)
- Each check fails when the behavior breaks — pass; the new human-fix asserts fail on the old ship.sh (docs/tests/test-promote-plan-members.sh:45)
- Each test case names the failure it guards — pass (docs/tests/test-promote-plan-members.sh:42)
- Done when met by the change, Proof line passed — fail, fixed: a person's open fix got the agent step (docs/sprintbias/scripts/ship.sh:815)
- Bash 3.2 safe, touched scripts run under /bin/bash — pass (docs/sprintbias/scripts/ship.sh:813)

**Breaker**: 12 cases tried · 1 fixed · 0 filed · $0.94

**Proof**: 2026-12-15 · bash docs/tests/test-promote-plan.sh && bash docs/tests/test-promote-plan-members.sh · pass

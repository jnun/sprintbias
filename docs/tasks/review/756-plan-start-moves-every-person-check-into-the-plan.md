# Task 756: Plan start moves every person check into the plan's one human test and names the person's steps up front

**Feature**: none
**Created**: 2026-12-01
**Plan**: 52
**From plan**: none
**Depends on**: 778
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

- [x] `plan start` moves every member's `## Signoff (human)` checks into the plan's human test, tagged `#ID:`. The member's section is left empty. The plan file's own checks move the same way. `bash docs/tests/test-human-test.sh`
- [x] A check added to a member later moves on the next refresh (`plan start`, `work plan:N`, `plan check N`). A check already in the human test is not added again. `bash docs/tests/test-human-test.sh`, `bash docs/tests/test-work-pipeline.sh`
- [x] The refresh only appends. A line the person edited stays as they wrote it. The code that kept two copies in step is gone. `bash docs/tests/test-human-test.sh`
- [x] `#ID assumed:` lines are copied from a member's `### Assumptions`, and the member keeps them. `bash docs/tests/test-human-test.sh`
- [x] When `plan start` ends, it names each person-only task in one line: `You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID`. `plan check N` lists the same lines while they are open. `bash docs/tests/test-person-only.sh`, `bash docs/tests/test-plan-lifecycle.sh`
- [x] Agents never wait on a person-only task or the human test, unless the task carries `**Safety hold**:`. `bash docs/tests/test-person-only.sh`
- [x] The task guide, `help/plan.md` and the manual's **human test** glossary line say a plan moves its checks into the one human test. `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: checks move out of the members, because one home per check removes the sync code and leaves agent work free of person steps.
- Decided: `plan start` does the move, not `plan think`, because every plan runs `plan start` and `plan think` is optional; the move is a shell edit with no AI pass.
- Decided: the move repeats on every refresh, because polish and workers can add checks after the start.
- Decided: assumption lines are copied, not moved, because they belong to the worker's record.
- Decided: only checks that need a person reach the human test, because the readiness check already moves anything a test can prove into Done when.
- Decided: a member's emptied `## Signoff (human)` keeps its heading, because polish and workers add later checks under it and the next refresh moves them.
- Decided: `test.md`, `audit.md` and the task template are reworded with the guide, because shipped docs that say "join" or "gather" would describe the old copy.
- Consequence: after `plan start`, a member's human checks live only in the plan's human test, was a copy in each member as well, because each check has one home.
- Consequence: `plan start` names each person-only step, was a count ("N yours"), because the person should learn of a blocking step at the start.

## References

- docs/sprintbias/lib.sh: `sprintbias_plan_human_checks`, `_sprintbias_human_test_refresh`, `sprintbias_plan_ensure_human_test`
- docs/sprintbias/scripts/plan-start.sh (the "N yours" line and the human-test line)
- docs/sprintbias/scripts/plan-check.sh (close steps)
- docs/sprintbias/scripts/polish-lib.sh `_sb_polish_signoff` (adds a person step to a member's Signoff)
- DOCUMENTATION.md glossary: **human test**, **person-only task**
- docs/sprintbias/ai/task-creation.md (the person-only check paragraph and the "copied word for word" line)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/ai/task-creation.md, docs/sprintbias/help/plan.md, docs/sprintbias/scripts/chat-plan.sh, docs/tasks/.TEMPLATE-task.md, docs/plans/.TEMPLATE-plan.md, DOCUMENTATION.md, CHANGELOG.md, docs/tests/test-human-test.sh, docs/tests/test-person-only.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-work-pipeline.sh
**Uses:** docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/ship.sh, docs/tests/lib-work-stub.sh, docs/tests/lib-work-pipeline.sh
**Sources:** `DOCUMENTATION.md` (product manual and glossary), `docs/sprintbias/help/_registry` (command catalog; `plan` output changes, no new command or flag), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/guides/build.md` → ## Docs in step (which docs change with the code); `docs/sprintbias/guides/doc-style.md` → ## Terminal Cards (the new `plan start` / `plan check` lines) and ## Voice (guide and manual wording)
**Terms:**
- **human test** — one `**Owner**: human` task per plan holding every person-only check as one walkthrough; `ship plan:N` closes it with the plan, or with `--test-later` the plan closes now and `ship --accept <id>` closes the test later.
- **person-only task** — an `**Owner**: human` task with no `## Results` section (a store listing, an approval); agents leave it where it sits and the person closes it with `./sprint.sh ship --accept <id>`; it holds a dependent only with `**Safety hold**: <why>`.
**Conflicts:**
- `docs/sprintbias/ai/task-creation.md` says a Signoff line "is copied word for word into the human test, so reword a check at its source task" → after the move the source is empty; the guide says to write the check in the task before `plan start` and to edit it in the human test after.
- `test.md` (## Signoff line), `audit.md` (Person steps) and `.TEMPLATE-task.md` say checks "join" or "gather into" the human test → the templates are reworded to "move into"; `test.md` and `audit.md` are governing policy docs that stay as written ("joins" still holds after a move), so their wording is a Doc follow-up.
- `plan-check.sh` labels every `**Owner**: human` member "human test — yours to run", a person-only task included → a person-only task gets the new "You need to do #ID …" line; only the plan's human test keeps that label.
- `_sprintbias_human_test_refresh` pairs a reworded tagged check with a stale line and swaps it (the two-copy sync) → removed; refresh appends only new lines, per Done when.

## Questions

**Status: READY**

### Already complete
- Agents already build past a person-only task: `sprintbias_dep_landed` in `docs/sprintbias/lib.sh` treats person work as landed unless `sprintbias_is_safety_hold` holds; `work.sh` names the Safety-hold case. The "agents never wait" outcome needs a test case in `test-person-only.sh` (and a check that the human test holds nothing), not new code.
- `sprintbias_plan_human_checks` already gathers `#ID:` Signoff items and `#ID assumed:` lines from members (prerequisites first) and the plan's own checks; `sprintbias_plan_ensure_human_test` runs from `plan-start.sh`, `pipeline.sh` (`work plan:N`), `polish-lib.sh` and `ship.sh`.
- Refresh already skips a line already in the human test.

### Remaining work
- Move, not copy: after gathering, empty each member's `## Signoff (human)` (heading kept) and the plan file's own; leave `### Assumptions` in place (copied, tagged `#ID assumed:`).
- Drop the reword/swap pairing in `_sprintbias_human_test_refresh`; refresh appends only, and a person-edited line stays untouched.
- Make `plan check N` refresh the human test too, so a check added later moves there (plan start and `work plan:N` already call it).
- `plan start` ends with one `You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID` line per open person-only member, replacing the "N yours" count; `plan check N` prints the same lines while they are open.
- Update `task-creation.md`, `help/plan.md`, the manual's **human test** glossary line (and `test.md`, `audit.md`, `.TEMPLATE-task.md` wording) to say checks move into the one human test; add a `### Changed` bullet to `CHANGELOG.md`.
- Tests: extend `test-human-test.sh` (move, empty source, append-only, edited line kept, assumptions copied, no duplicate), `test-person-only.sh` (named lines, no wait without Safety hold), `test-plan-lifecycle.sh` and `test-work-pipeline.sh` (refresh on `work plan:N`).

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `plan start` (and every human-test refresh) now moves each member's and the plan's `## Signoff (human)` checks into the plan's one human test, appends only, copies assumptions, and ends by naming each person-only step as `You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID`, which `plan check N` repeats while open.

Tests run: `bash docs/tests/test-human-test.sh` (154/0), `bash docs/tests/test-manual-lean.sh` (118/1, pre-existing word count), `bash docs/tests/test-person-only.sh` (114/0), `bash docs/tests/test-plan-lifecycle.sh` (272/1, the known `gate work work` case below), `bash docs/tests/test-work-pipeline.sh` (79/0), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`, `bash docs/tests/test-policy.sh`, and the neighbors that read the human test (chat, crew, done-when, edge-cases, finish-rule, manual-lean, next-action, promote, promote-break, scrub-scaffold, start, status-feedback).

What the new tests guard:
- `test-human-test.sh` §9: the move empties each member's and the plan's Signoff (heading and comments kept, wrapped lines removed whole), a later check moves on refresh, a check already there is not added twice, the person's rewording, ticks and deletions survive a refresh, assumptions are copied and kept, the two-copy sync is gone. §5 now asserts a person-reworded tagged line stays.
- `test-person-only.sh` §5: `plan start` and `plan check N` print the `You need to do` line per open person-only task, drop it once done, and the table row no longer calls it the human test. §2: a dependent of the human test lands; only a Safety hold holds.
- `test-plan-lifecycle.sh`: `plan start` moves a check; `plan check N` moves one added later, writes nothing on a second run, and leaves an unstarted plan alone.
- `test-work-pipeline.sh` Test 4: a polish person step moves into the human test, tagged, and leaves its task.

### Decided
- Decided: fixed help/plan.md names every refresh that moves a later Signoff check (`plan start`, `work plan N`, `plan check N`), because it named only `plan check N` while all three call sprintbias_plan_ensure_human_test
- Consequence: after `plan start`, a member's human checks live only in the plan's human test, was a copy in each member as well, because each check has one home.
- Consequence: `plan start` names each person-only step, was a count ("N yours"), because the person should learn of a blocking step at the start.
- Decided: the move empties a source only of checks the human test now holds (matched by `#ID: text`), because a failed or partial write must never lose a check.
- Decided: `plan check N` refreshes only a started plan (state past backlog), because an unstarted plan's checks belong to `plan start`, and a read of a backlog plan should write nothing.
- Decided: the human test itself now counts as met for a dependent (`sprintbias_dep_landed` reads any `**Owner**: human` task), because a task depending on it would otherwise wait in review/ with no proof; a Safety hold still holds.
- Decided: a reworded assumption is appended beside the earlier line, because the refresh only appends; the person deletes the stale one.
- Decided: the gate-time `⊘ yours → stays in backlog/` line stays, its `Done it?` follow-up goes, because the closing `You need to do` line names the close command once.
- Decided: `help/plan.md` was trimmed elsewhere so the page ends shorter than before, because the help word cap was already over from other work.
- Decided: fixed `sprintbias_plan_person_steps` skips a **Safety hold** task, because that decision is already named under Needs you, so `plan check` named it twice (the plan-board golden, #131); `bash docs/tests/test-person-only.sh`, `bash docs/tests/test-plan-board.sh`.
- Decided: fixed `help/plan.md` keeps "after the change" for a `sweep` task, and test-plan-think-report.sh pins the trimmed Shape-block wording, because the trim dropped that fact and the test still read the old sentences; `bash docs/tests/test-plan-think-report.sh`.

### Edges found
- dependency: a task depending on the plan's human test waited forever (review/, no proof); fixed in `sprintbias_dep_landed`.
- wrapped check: a moved check's continuation lines must leave with it; covered.
- assumption edited in the human test: the source wording is added again on the next refresh, since assumptions stay in their task and match by text.

### Test log
- `bash docs/tests/test-plan-lifecycle.sh` — "unvetted next/: the gate ran, then the worker (expected 'gate work', got 'gate work work')": single-task `work 600`, no plan, no human test; already logged in #786's Test log as from earlier uncommitted work on the stub. Not this change.
- `bash docs/tests/test-policy.sh` — `work.sh is 2799 lines, over its cap of 2750` and `help/*.md + _registry at most 11000 words (11072)`: both over before this change (work.sh untouched here; `help/plan.md` is 1045 words, was 1046).

- `bash docs/tests/test-manual-lean.sh` — `manual is 2509 words (> 2500)`: 2509 before this change too (other uncommitted manual edits); the **human test** glossary line was reworded to add no words.

### Doc follow-ups
- `docs/sprintbias/guides/test.md` — the ## Signoff line says a person check "joins" the plan's human test; "moves into" matches the new behavior.
- `docs/sprintbias/guides/audit.md` — Person steps says a device check "joins" the human test; "moves into" matches.
- `docs/sprintbias/scripts/crew.sh` — the plan-close lead line says to keep check text "because the refresh matches by text"; after the move only assumptions are matched, so the reason can shrink.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/chat-plan.sh
- docs/sprintbias/ai/task-creation.md
- docs/sprintbias/help/plan.md
- docs/tasks/.TEMPLATE-task.md
- docs/plans/.TEMPLATE-plan.md
- DOCUMENTATION.md
- CHANGELOG.md
- docs/tests/test-human-test.sh
- docs/tests/test-person-only.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-work-pipeline.sh

**Proof**: 2026-12-04 · bash docs/tests/test-human-test.sh && bash docs/tests/test-person-only.sh && bash docs/tests/test-work-pipeline.sh · pass

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed

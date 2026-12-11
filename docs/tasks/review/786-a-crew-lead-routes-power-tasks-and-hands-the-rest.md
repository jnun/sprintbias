# Task 786: A crew lead routes power tasks and hands the rest of its plan to work

**Feature**: none
**Created**: 2026-12-03
**Plan**: 52
**From plan**: none
**Depends on**: 785, 772
**Dependents**: 787
**Parent**: 759
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh, docs/tests/test-work-parallel.sh, docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

A crew lead given a plan runs every task itself, as subagents in waves. That bypasses `work`, so its hold, its landing check and its Cost line never see the work. Plan 52 leaves one way to run a plan: `work`. The lead should route only what needs a member's power and hand the rest to `work`.

## Done when (automated)

- [x] `crew <lead> plan:N` sets **Crew** on every plan task that needs a member's power, all at once. Then it starts `work plan:N` for the rest. The lead runs no plan task as a subagent. `bash docs/tests/test-crew.sh`
- [x] A member takes a task routed to it once that task's **Depends on** are in review/ or done/. It needs no word from the lead. `bash docs/tests/test-crew.sh`
- [x] When the last plan task lands, from `work` or from a member, the plan's next step reads `./sprint.sh ship plan:N`. `bash docs/tests/test-crew.sh`
- [x] `work` and `work plan:N` leave a next/ task whose **Crew** names a member: it never claims it, and its end-of-run lines name the task and the member. `bash docs/tests/test-work-parallel.sh`
- [x] `work plan:N` keeps running while a plan task it can start later waits on a task routed to a crew member, and starts it once that task lands in review/. `bash docs/tests/test-work-parallel.sh`
- [x] `guides/crew.md` ## How the lead works describes routing power tasks and starting `work plan:N`, with no rows for subagent runs, waves or draining a free wave. `bash docs/tests/test-crew.sh`
- [x] `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Consequence: the lead routes only tasks that need a member's power and starts `work plan:N` for the rest, was the lead running every plan task as its own subagents in waves, because plan 52 leaves one way to run a plan (`work`), so its hold, landing check and Cost line cover crew runs too.
- Decided: the lead routes every power task at start, because a member then starts the moment its prerequisites land, and the lead is never the bottleneck and its context stays small.
- Decided: the lead sets **Crew** before it starts `work plan:N`, because `work` would otherwise claim a power task.
- Decided: `work`'s queue builder (`_queue_files`) skips a next/ task whose **Crew** names a member, beside the **Owner**: human skip, because today it skips only person tasks and would claim a routed one. A **Crew** of `none` or empty stays work's.
- Decided: a dead member's routed task stays with that member, and `plan check N` names it as waiting on the member, because re-routing is the lead's call and a silent claim by `work` would race a member that restarts.
- Decided: `work plan:N` waits (as it waits on its own running tasks) while a routed task in next/ or doing/ blocks one of its plan tasks, because otherwise it ends early and the lead must restart it on every member landing.
- Decided: members run in their own sessions (`crew up` opens the Active: ones), because the lead runs no subagents; the member prompt's "take what the lead routes" becomes "take each task routed to you once its Depends on are in review/ or done/".
- Decided: the lead's per-task subagent, wave and "one coordination path per stretch" prompt lines go here (they contradict the new rule); the wider cut of crew code, help and handoff is #787's.
- Decided: the third outcome rests on `plan check` reading review and naming `ship plan:N` (`plan-check.sh`, already in place); this task proves it holds when the last landing comes from a member and when it comes from `work`.
- Decided: the plan closes with `ship plan:N`, which polishes first when it needs to (#772), because that keeps the person's sign-off to one command.
- Guides: `docs/sprintbias/guides/crew.md` ## How the lead works.

## References

docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/guides/crew.md
docs/sprintbias/scripts/plan-check.sh
docs/tests/test-crew.sh
docs/tests/test-work-parallel.sh

## Grounding

**Touching:** docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/guides/crew.md, docs/sprintbias/help/crew.md, docs/tests/test-crew.sh, docs/tests/test-work-parallel.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/tests/lib-work-stub.sh, docs/tests/lib-pty.sh

**Sources:** `DOCUMENTATION.md` (product manual; the crew and lead words), `docs/guides/running-tests.md` (how we prove work), `CLAUDE.md` (## Human-owned actions)
**Standards:** `docs/sprintbias/guides/crew.md` → ## How the lead works (the lead's duties this task rewrites); `docs/sprintbias/guides/build.md` → ## Grounding (Touching and Uses); `docs/sprintbias/guides/test.md` → ## Proving work; `docs/sprintbias/guides/doc-style.md` for the guide text
**Terms:**
- **crew** — named AI sessions, one file each in `docs/crew/`; a member's *May touch* is its **lane**, the **lead** (`**Lead**: yes`) holds a plan and routes its tasks, and **emit** is sprint.sh handing its prompt to the agent already running it.
**Conflicts:**
- The task's Notes said `work` already leaves a task with **Crew** set; `_queue_files` in `work.sh` skips only **Owner**: human tasks → the skip is added here as a Done when line.
- `guides/crew.md` ## How the lead works and the lead prompt in `crew.sh` tell the lead to run members as subagents in waves → this task rewrites those rows and lines; the rest of the crew cut stays with #787.
- The glossary's "the lead holds a plan and routes its tasks" still holds → no glossary change.

## Questions

**Status: READY**

### Already complete
- `plan-check.sh` names `ship plan:N` as the next step when every member reads review (the `review)` case); `test-plan-board.sh` covers it.
- `work.sh` leaves a stalled doing/ task with **Crew** set to the crew (the stall sweep); `sprintbias_task_held_live` in `lib.sh` treats a live member session as a hold.
- `crew.sh` sets a plan's **Crew** (`assign_plan`) and the lead prompt already routes by setting each task's **Crew**.

### Remaining work
- Lead prompt (`crew.sh`): route every power task at start, then start `work plan:N`; drop the subagent, wave (`sprintbias_plan_waves` block) and free-wave lines.
- Member prompt: take a routed task once its Depends on are in review/ or done/, unprompted.
- `work.sh` `_queue_files`: skip a next/ task with a member **Crew** and name it at run end; `work plan:N` waits on routed prerequisites instead of ending.
- Rewrite `guides/crew.md` ## How the lead works rows to match.
- Tests in `test-crew.sh` and `test-work-parallel.sh` for each Done when line; a Changed bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A crew lead now routes only power tasks (setting **Crew** all at once) and starts `work plan:N` for the rest; `work` leaves routed tasks to their members, names them at run end, and a plan run waits on a routed prerequisite and starts its dependent once it lands.

Tests run: `bash docs/tests/test-crew.sh` (504 passed), `bash docs/tests/test-work-parallel.sh` (235 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`, and neighbors `test-work-resume.sh`, `test-fast.sh`, `test-plan-board.sh` (all pass). `test-plan-lifecycle.sh` has one failure outside this change (see Test log).

### Decided
- Decided: fixed help/work.md and the command-matrix work rows say work leaves a task whose **Crew** names a member to that member, because help work named only person-only tasks as left alone
- Decided: fixed help/work.md and the command-matrix work rows now say `work` leaves a task whose **Crew** names a member to that member, because help work named only person-only tasks as ones it leaves, so a person reading it expected work to claim a routed task; `bash docs/tests/test-crew.sh` (Test 22), `bash docs/tests/test-policy.sh`.
- Decided: fixed guides/crew.md ### Closing a plan now has the lead run `./sprint.sh ship plan:N </dev/null` (which polishes when the code moved), because the guide said `polish plan:N` while the lead prompt in crew.sh and ship plan:N's own polish say ship, so a lead following the guide polished twice
- Consequence: the lead routes only tasks that need a member's power and starts `work plan:N` for the rest, was the lead running every plan task as its own subagents in waves, because plan 52 leaves one way to run a plan (`work`), so its hold, landing check and Cost line cover crew runs too.
- Decided: `work` reads any **Crew** value other than empty or `none` as routed (`_routed_to` in `work.sh`), because a task carries a member name there only when the lead or a member set it; a stale name shows up in the run-end "Routed" lines, never silently.
- Decided: `work` also leaves a routed task in doing/ to its member at run start and as a prerequisite, live session or not, because the mid-run stall sweep already does so and the Notes rule a dead member's task stays with it; this is a change from resuming a dead member's doing/ claim at run start.
- Decided: the wait on a routed prerequisite holds only `work plan:N`, not a plain `work`, because the Notes scope it to the plan run and a plain queue run ending with the task named is the safer default.
- Decided: the wait prints one line per task (`⏸ #412 waits on #411 (crew: dill); it starts once that lands in review/`), and the run-start hold banner names a routed prerequisite as `routed to crew: <member>`, because a polling run with no word looks stuck.
- Decided: `sprintbias_plan_waves` is deleted from `crew.sh`, because the wave layout was its only use.
- Decided: `help/crew.md` lines that described waves, subagent starts and the free-wave drain are rewritten here, because they contradicted the new rule; the handoff and restart text stays for #787.

### Edges found
- crew claim: a dead member's doing/ task (Crew set) was resumed by `work` at run start; now left to the member (test-work-parallel s17, new check).
- plan run: every remaining plan task routed → the run names them and ends rather than polling (test-work-parallel s18, "a queue of only routed tasks").

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/guides/crew.md
- docs/sprintbias/help/crew.md
- docs/tests/test-work-parallel.sh
- docs/tests/test-crew.sh
- CHANGELOG.md

New tests guard: s18 in test-work-parallel.sh — a `work` run claiming a task the lead routed to a member (two sessions on one task), and `work plan:N` ending early while a task waits on a member (the lead restarting it on every landing); Test 19 in test-crew.sh — the plan's close step missing when the last landing comes from a member; Test 20 — the guide drifting back to wave/subagent rows.

**Proof**: 2026-12-04 · bash docs/tests/test-crew.sh && bash docs/tests/test-work-parallel.sh && bash docs/tests/test-docs.sh · pass

## Test log
- `bash docs/tests/test-work-parallel.sh` — "a dead member's claim holds nothing: 294 runs" failed: the check read any "(crew: dill)" text as a hold, and the new run-start line names the routed doing/ claim. Narrowed the check to a `#294 waits` line and added a check that the claim stays with its member.
- `bash docs/tests/test-plan-lifecycle.sh` — "unvetted next/: the gate ran, then the worker (expected 'gate work', got 'gate work work')": single-task `work 600`, a path none of this change reaches (no **Crew**, no deps, `_SINGLE`); the file's stub was switched to `lib-work-stub.sh` by uncommitted earlier work. Left to that work.


**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed

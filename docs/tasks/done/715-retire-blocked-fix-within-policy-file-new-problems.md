# Task 715: Retire blocked/: fix within policy, file new problems to backlog, hold the plan for a decision

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 710
**Dependents**: 716, 721, 722
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-validate-tasks.sh, docs/tests/test-setup-guard.sh
**Refined**: 0
**Reworked**: 0

## Problem

blocked/ is a dead-end folder agents park work in under ambiguity. Every job it does is already done elsewhere: backlog holds undefined work, Depends on holds waiting work, a stub plus an Owner: human task holds missing access. Four paths still move tasks there (gate-lib.sh ~481 BLOCKED verdict, work.sh ~2106 and work-emit.sh ~191 "cannot start", chat.sh ~336 DEMOTE, lib.sh ~4529 budget stop), and ~26 shipped files handle it.
## Done when (automated)

- [ ] Resolvable within policy and permission: the agent fixes it, writes a `Decided:` line in the task and the run journal, and continues (build.md states this once as the rule; the worker and gate prompts point to it)
- [ ] A new problem found while working: a new task is created with Problem and Done when filled, placed in backlog/ with **From plan** set, and listed under the run's end report heading for the person
- [ ] An important decision only the person can make: the task returns to next/, an `**Owner**: human` decision task naming the question is filed in the same plan, the task Depends on it, `work` skips both, and `plan check <id>` prints the plan held on that decision (folder word plus cause; exit 3 kept)
- [ ] The budget stop returns the task to next/ to resume
- [ ] No script moves a file into docs/tasks/blocked/; the gate's verdicts are READY, COMPLETE or the decision path above; setup.sh creates no blocked/ folder and moves any existing blocked/ files to backlog/; `validate --fix` does the same
- [ ] DOCUMENTATION.md, the help pages and the prompts name five states: backlog, next, doing, review, done (`grep -rn 'blocked/' docs/sprintbias DOCUMENTATION.md GETSTARTED.md sprint.sh` finds only the migration lines)
- [ ] The named Tests pass (`bash docs/tests/test-work-landing.sh`, `bash docs/tests/test-plan-lifecycle.sh`, `bash docs/tests/test-validate-tasks.sh`, `bash docs/tests/test-setup-guard.sh`), plus the stale-reference check (`bash docs/tests/test-no-stale-refs.sh`)

## Signoff (human)

- Read DOCUMENTATION.md's folder table and the `work` end report after a run that filed a new problem and one that hit a person-only decision: the five states and the held plan read plainly, with one next step each.

## Notes

Audit follow-up from the six-auditor review; git history shows 4 moves into blocked/ ever. plan check's derived warning (stalled claim, sent back twice, missing file) stays as a computed reading, printed as the folder word plus the cause. Keeps memory rules: dependent is not blocked; human only on a written-goal conflict.

Owner's rule (2026-11-29): "Anything the agent finds that can be resolved without involving a person is just fixed. If it can be done within policy and permission, we just do it and move on. We can note it in the log, and drive forward." "When problems are unveiled, a new task is created and filled in, placed in backlog, then the user is notified." "When something is broken and needs intervention (important decisions) it goes back to sprint and the plan gets hung up."
- Decided: a gate question with no reasonable default no longer stamps BLOCKED; the gate files the `**Owner**: human` decision task, writes its id into this task's **Depends on**, and stamps READY, because the Depends on machinery already holds work and the verdict set shrinks to READY and COMPLETE with no new verdict word.
- Consequence: the decision task holds its dependents through the existing `**Safety hold**: <the question>` line, was a hold for security or safety risks only, because a person-only decision is the one other case where building ahead wastes work; it departs from "It holds no other task unless it carries `**Safety hold**: <why>`, for a security or safety risk" in `DOCUMENTATION.md`, which this task rewrites to name both cases.
- Consequence: the task folders are five (backlog, next, doing, review, done), was six with `blocked/` ("cannot go on without you", DOCUMENTATION.md folder table and the **blocked ≠ dependent** distinction), because every job blocked/ did has a home: undefined work in backlog/, waiting work on Depends on, decisions on an Owner: human task.
- Consequence: a worker's `**Result**: blocked` Outcome becomes a decision task plus a return to next/ (or a new backlog task for a new problem), was a move to blocked/, because the owner's rule sends broken work back to the sprint and hangs the plan.
- Consequence: `plan check` reads a plan held on a decision as `next (held on #N: <question>)` and keeps exit 3; the derived causes (stalled claim, sent back twice, missing file) print as the folder word plus the cause, was the plan state word "blocked", because state words are the folder words.
- Decided: the budget stop leaves the task in next/ with its `**Result**: budget` Outcome, so the next `work` resumes it and the plan reads `doing (… paused)` as today, because that is the only reading the plan summary ever gave it.
- Decided: setup.sh and `validate --fix` move each file in docs/tasks/blocked/ to backlog/ and remove the empty folder, because a mis-filed or undefined task belongs in backlog (owner rule: when in doubt, files go to backlog).
- Decided: `chat <id>`'s close-the-loop and DEMOTE branches retire with blocked/; a task chat finds unready returns to backlog/, because backlog holds undefined work.
- Decided: the ~60 test scripts that seed or assert blocked/ are rewritten to the new routes in this task, because the suite has to stay green at plan close.

## References

- `docs/sprintbias/scripts/gate-lib.sh` (BLOCKED verdict, demote sweep ~823-910)
- `docs/sprintbias/scripts/work.sh` (~421, ~567, ~924-944, ~1004, ~2057-2135 landing routes, ~1420 end report)
- `docs/sprintbias/scripts/work-emit.sh` (~129-192)
- `docs/sprintbias/scripts/chat.sh` (~290-336 close-the-loop, DEMOTE)
- `docs/sprintbias/lib.sh` (~1561-1590 finishing rule, ~1974-2006 dependent walkthrough, SPRINTBIAS_STAGES ~2033, OPEN_STAGES ~3457, `_sprintbias_budget_stop` ~4505)
- `docs/sprintbias/scripts/plan-check.sh` (exit 3, cause labels)
- `setup.sh` (:179 mkdir, :2104 folder loop), `docs/sprintbias/scripts/validate-tasks.sh`
- `DOCUMENTATION.md` (:38-48 glossary, :151 folder table, :164 blocked ≠ dependent)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/{gate-lib,work,work-emit,plan-check,status-task,validate-tasks,chat,chat-folder,chat-bugs,chat-plan,plan-start,plan-think,create-plan,promote-to-sprint,promote,plan-done,crew,pipeline}.sh, sprint.sh, setup.sh, DOCUMENTATION.md, GETSTARTED.md, docs/sprintbias/help/*, docs/sprintbias/guides/{build,use_chat}.md, docs/sprintbias/ai/task-creation.md, docs/guides/command-matrix.md, CHANGELOG.md, docs/tests/*
**Sources:** `DOCUMENTATION.md` (manual: folder states, glossary, finishing rule), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/running-tests.md` (test ladder), `CLAUDE.md` (human-owned actions)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding and ## Docs in step (the fix-within-policy rule is written once here); `CLAUDE.md` → Guiding principles 3 and 4 (folder words, positive rules)
**Terms:**
- **blocked ≠ dependent** — "*Blocked* = *this* task can't start (no reasonable reading of it); fix with `chat <id>`, then re-gate. A question is decided, not blocked (rule 6). *Dependent* = clear but waiting on another task via `Depends on`; it stays where it is." (retired by this task; *dependent* keeps its meaning)
- **plan states** — "`status` and `plan check` read each plan in folder words, from its members' folders: backlog, next, doing (running, or paused when no live run holds an open member), blocked (the note names the first cause), review (every member landed), done." (blocked leaves the list)
**Conflicts:**
- The gate prompt (lib.sh finishing rule, gate-lib.sh) and DOCUMENTATION.md :86 define blocked/ as the home for work with no reasonable reading → this task rewrites both to the five-state rule; recorded as the Consequences above.
- Owner: human tasks hold nothing without a Safety hold (DOCUMENTATION.md :38-39) while Done when needs `work` to skip the decision's dependent → the decision task carries a Safety hold line (Consequence above).
- Task 716 (one vocabulary) and 709 (drops `chat <folder>` and chat-sprint overlap) touch the same words and scripts → this task removes blocked/ only; 709 lands first via 710, 716 builds on this.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- gate-lib.sh still stamps BLOCKED and moves to blocked/ (:48, :481, :556); the demote sweep moves READY-with-questions to blocked/ (:823-910).
- work.sh routes worker-blocked and budget stops to blocked/ (:2057-2135); work-emit.sh tells the agent to mv into blocked/ (:190-192).
- setup.sh creates blocked/ (:179, :2104); DOCUMENTATION.md lists six folders (:135, :151).
- `grep -rn 'blocked/'` over shipped files finds 170 lines in 29 files; ~60 test scripts reference blocked.

### Remaining work
- Write the fix-within-policy rule once in build.md and point the worker and gate prompts at it.
- Route a worker's new problem to a filled backlog task with **From plan**, listed under the end report's "Needs your attention" heading.
- Route a person-only decision to next/ plus an Owner: human decision task with a Safety hold, the task Depending on it; plan check prints the held plan and exits 3.
- Leave a budget stop in next/; drop BLOCKED from the gate; retire chat's close-the-loop/DEMOTE branches.
- setup.sh and `validate --fix` migrate blocked/ files to backlog/ and create no blocked/ folder; add RETIRED notes as needed.
- Rewrite DOCUMENTATION.md, GETSTARTED.md, help pages, prompts and the tests to five states; the grep finds only migration lines.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-29 · proof failed: bash docs/tests/test-work-landing.sh · exit 1 · failed all 3 runs

        FAIL: Ctrl-C: work says it was interrupted (missing: ▸ Interrupted)
        FAIL: Ctrl-C: work took 122s to end
        FAIL: parallel INT group: work exits 130 (expected '130', got '0')
        FAIL: parallel INT group: work says it was interrupted (missing: ▸ Interrupted)
        FAIL: parallel INT group: work prints its closing line (missing: In-progress tasks left)
        FAIL: parallel INT group: work took 122s to end
        FAIL: parallel INT pid: work exits 130 (expected '130', got '0')
        FAIL: parallel INT pid: work says it was interrupted (missing: ▸ Interrupted)
        FAIL: parallel INT pid: work prints its closing line (missing: In-progress tasks left)
        FAIL: parallel INT pid: work took 123s to end
      Results: 186 passed, 10 failed

## Completed

**Summary**: blocked/ is retired. Work that policy and permission allow is fixed and recorded. A new problem becomes a filled backlog/ task listed in `work`'s end report. A decision only the person can make becomes an **Owner**: human decision task, with the question as its **Safety hold**; the task waits on it in next/ and `plan check` reads the plan as `next (held on #N: …)`, exit 3. A budget stop returns the task to next/ to resume. setup.sh and `validate --fix` move old blocked/ files to backlog/.

### Decided
- Consequence (from Notes, holds): a gate question with no reasonable default files the person's decision task and stamps READY; the verdicts are READY and COMPLETE.
- Consequence (from Notes, holds): the decision task holds its dependent through **Safety hold**: <the question>; DOCUMENTATION.md now names both cases (safety risk, person-only decision).
- Consequence (from Notes, holds): five task folders, was six with blocked/ and the **blocked ≠ dependent** distinction.
- Consequence (from Notes, holds): a worker's decision Outcome becomes a decision task plus a return to next/.
- Consequence (from Notes, holds): a plan with a cause reads its folder word plus the cause note, was the plan word "blocked"; exit 3 kept.
- Consequence: the worker's Outcome word for a person-only call is `**Result**: decision`, was `**Result**: blocked` (an older file's `blocked` reads the same), because the folder word retires and the result names what is needed.
- Consequence: `plan check` and `status <id>` head their cause list "Needs you:", was "Blocked:"; status drops its Blocked row and reads "Next: N ready to work (the sprint; K held on your decision)", because state words are the folder words.
- Consequence: `chat blocked` prints a one-line retired note and exits 1, was the blocked/ folder sweep; chat's close-the-loop and DEMOTE branches retire and an unready task returns to backlog/.
- Decided: the shell, not the reviewer, files the decision task, through one helper (`sprintbias_hold_on_decision`), from a question left with no suggestion, because a fixed shell step beats an agent re-deciding; in emit mode the next `work`'s next/ sweep files it.
- Decided: a READY Done when that names no test returns the task to backlog/ (stamp dropped, a Decided note says why), and a decision task that cannot be filed does the same, because undefined work belongs in backlog and nothing is worked on a guess.
- Decided: person work never keeps a dependent out of next/ (`sprintbias_deps_not_sprint_ready`); a Safety hold holds the run there instead, because the Done when puts the held task in next/.
- Decided: the decision task joins the plan's member list, because the Done when files it "in the same plan"; as person work it counts with the human column, never in total.
- Decided: new problems in the end report are the backlog/ tasks that appeared during the run (a snapshot at start), because the worker files them with `newtask` and the shell sees them without parsing the session.
- Decided: build.md ## Every change carries the fix-within-policy rule, as the Done when asks, though the policy docs normally change only by Doc follow-up, because this task is the owner's written rule change (2026-11-29, Notes).
- Decided: a `decision_filed` run-journal event records each filed decision; the agent's Decided: lines stay in the task file, which `work`'s end report already lists.
- Decided: fixed test-finish-rule.sh, which still asserted the retired blocked/ wording (the rule's blocked/ line, the gate's BLOCKED verdict, `Cannot start`, the sweep's BLOCKED status, status's Blocked row); it now asserts the five-state text (fix within policy, the decision task holding next/, UNDEFINED in the sweep, the held count in status) and that no prompt routes to blocked/, because this task changed those surfaces and the plan-48 suite failed on the stale checks.
- Decided: fixed test-plan-think-report.sh's order check to match `exec bash "$_CHAT_PLAN"`, because the polish pass changed the hand-off line and the awk pattern only matched the bare `exec` form; the report still prints first.

### Assumptions
- A fresh install from src/ creates no blocked/ folder once `./ship.sh` mirrors these files; today's src/ still holds the old scripts, which recreate it.

### Edges found
- Again and after: an empty backlog/ made the run's start-of-run snapshot exit under `set -e` and end every run silently; fixed (`if` in place of `&&`), caught by test-work-landing.
- Malformed: a sandbox with no task template cannot file a decision task; the gate now returns the task to backlog/ instead of working it.
- State left by an earlier version: an old reviewer's BLOCKED verdict, a worker's `**Result**: blocked`, and files in an old blocked/ folder each take the new route.
- Neighbors: a name already in backlog/ is never overwritten by the migration (left in place, named).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-emit.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/status-task.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/chat-bugs.sh
- docs/sprintbias/scripts/chat-plan.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/sprintbias/scripts/create-plan.sh
- docs/sprintbias/scripts/promote-to-sprint.sh
- docs/sprintbias/scripts/promote.sh
- docs/sprintbias/scripts/plan-done.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/work.md
- docs/sprintbias/help/status.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/validate.md
- docs/sprintbias/help/newtask.md
- docs/sprintbias/guides/build.md
- docs/sprintbias/guides/use_chat.md
- docs/sprintbias/ai/task-creation.md
- sprint.sh
- setup.sh
- DOCUMENTATION.md
- GETSTARTED.md
- docs/guides/command-matrix.md
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-work-landing.sh; bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-setup-guard.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed

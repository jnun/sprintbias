# Task 971: Emit mode runs a plan's test task through the harness, not a worker subagent

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: 976
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-plan-close.sh
**Refined**: 0
**Reworked**: 0

## Problem

In exec mode a plan's test task builds nothing: `_work_task` runs `_plan_test_task` (each member's **Tests**, then the full suite, failures to the fix pass) with no AI session. In emit mode (`work-emit.sh`, the mode a run takes inside an agent session such as Claude Code), the test task is listed with the other tasks and handed to a fresh worker subagent with the build prompt and a breaker. On 2026-12-14, `./sprint.sh work plan 75` from inside a Claude Code session emitted exactly that for #962: an AI worker would run by hand what the harness runs in one deterministic step, with no fix pass, and a breaker would attack a task that changed nothing.

## Done when (automated)

Delivers plan 76's Goal: emit mode runs the test task through the harness.

- [x] Emit mode lists a plan's test task apart from the worker tasks: once every other member has landed, the emitted instructions tell the agent to run one shell command that runs it the way exec mode does (`_plan_test_task`'s path, for example `SPRINTBIAS_MODE=exec ./sprint.sh work <id>`), with no subagent and no breaker. `bash docs/tests/test-work-plan-close.sh`
- [x] An emit run whose queue holds only the test task emits no worker or breaker prompt at all, only that command. `bash docs/tests/test-work-plan-close.sh`
- [x] An emit run with members still to build lists the test task last, after them, under the same one-command instruction. `bash docs/tests/test-work-plan-close.sh`
- [x] Run while a member is still unlanded, that one command holds the test task through #976's launch rule and its wait line names the member; emit adds no landed check of its own. `bash docs/tests/test-work-plan-close.sh`
- [x] Red, that one command files its fix tasks through the fix pass, leaves the test task in next/ and starts no AI CLI session; the emitted instructions then tell the agent to run `./sprint.sh work plan <N>` again, so its own subagents build the fixes and the test task reruns after them. A stub CLI that records each call shows zero calls. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: depends on #976, because the emitted command runs exec's path, and #976's launch rule there is the one place that holds the test task until every member lands.
- Decided: emit hands the test task back to the shell, because its job is deterministic (run tests, file fixes) and the harness already does it; an agent doing it by hand skips the fix pass.
- Decided: the emitted command stops after the fix pass files its fix tasks and starts no CLI worker for them, because exec's red path adds fixes to its pool and builds them with `$SPRINTBIAS_CLI` sessions, which would nest AI sessions inside the agent's own; the agent's next emit run builds them with fresh subagents instead. The worker picks the mechanism (for example an env flag that ends the exec run once the test task's job returns).
- Decided: the emit run's breaker step skips the test task, because it builds nothing to break; exec's `_break_this` already says so.
- Source: `./sprint.sh work plan 75` run inside this Claude Code session, 2026-12-14.

## References

docs/sprintbias/scripts/work-emit.sh (the emitted queue and worker prompt)
docs/sprintbias/scripts/work.sh (`_work_task`, `_plan_test_task`)
docs/sprintbias/lib.sh (`sprintbias_is_plan_test_task`, `sprintbias_ai_mode`)
docs/sprintbias/scripts/work-lib.sh (`_plan_test_task`, `_plan_test_joined`: the red path adds fix tasks to the pool)
docs/sprintbias/guides/test.md (the plan's test task)

## Grounding

**Touching:** docs/sprintbias/scripts/work-emit.sh, docs/sprintbias/scripts/work-lib.sh, docs/tests/test-work-plan-close.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/signoff-lib.sh

**Sources:** `docs/sprintbias/scripts/work-emit.sh` (emit mode's queue prompt), `docs/sprintbias/scripts/work.sh` (exec mode's run), `DOCUMENTATION.md` (the **test task** term), `docs/tests/` (the suite)
**Standards:** `docs/sprintbias/guides/test.md` → the plan's test task (after every member lands, member Tests then the full suite, failures to the fix pass); `docs/sprintbias/guides/doc-style.md` → ## Instructions (the emitted instruction's wording)
**Terms:**
- **test task** — one harness-run task per plan, `Tests for plan N: <plan title>`, listed last; once every other member lands, `work` runs each member's **Tests**, then the full suite, with no AI session, and its Proof line names the suite too; each failure goes to the fix pass.
**Conflicts:**
- The term says the test task runs "with no AI session", and exec's red path builds the fix tasks it files with CLI sessions inside the same run → the emitted command runs the test task and its fix pass only; the agent's next emit run builds the fixes (see ## Notes).

## Questions

**Status: READY**

### Already complete
- `work.sh` `_work_task` routes a plan's test task to `_plan_test_task` (work-lib.sh) with no session in exec mode; `_post_land` and `_break_this` skip proof rerun and breaker for it.
- `sprintbias_is_plan_test_task` (lib.sh) identifies the test task.
- `work-emit.sh` has no test-task branch: it lists every queued task alike and hands each to a worker subagent with the build prompt and breaker — the reported gap.

### Remaining work
- In `work-emit.sh`, split the test task out of `_task_list`: list it last under one shell-command instruction, with no subagent and no breaker; with only the test task queued, emit just that command.
- Make the emitted command run exec's test-task path and stop after the fix pass files fixes, starting no CLI session; tell the agent to rerun `./sprint.sh work plan <N>` when it reports fixes.
- Cases in `docs/tests/test-work-plan-close.sh` for each Done when line; a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: In emit mode, a plan's test task is no longer handed to a worker subagent; the emitted instructions list it last as one shell command (`SPRINTBIAS_MODE=exec _SPRINTBIAS_PLAN_TESTS=1 ./sprint.sh work <id>`) that runs exec's test-task path alone, holds on unlanded members, files fixes when red and starts no AI session.

### Decided
- Consequence: the emitted command carries a new internal env flag, `_SPRINTBIAS_PLAN_TESTS=1`, that a `work <id>` run reads to run only a plan's test task (no prerequisite chain, no readiness gate, fix tasks filed but not built), was none, because exec's `work <id>` brings in the test task's Depends on chain and builds it, and its red path builds fix tasks with CLI sessions; both would nest AI sessions inside the agent's own. The leading underscore keeps it with the other harness-internal variables, so no help page or command surface changes.
- Decided: the flag refuses a task that is not a plan's test task, because it skips the gate and chain, which only a harness-run task can do without a session.
- Decided (breaker): the flag keeps `work <id>`'s in-flight rule: a test task another live work run holds in doing/ stays with that run (`--force` takes it over), because two runs of the plan's tests file the same fixes twice. A test task in backlog/ names `./sprint.sh work plan N`; only review/ and done/ read "already passed".
- Decided (breaker): the emitted command line ends at the id, and its note sits on the line below, because a trailing `# plan N's …` comment pasted into interactive zsh (comments off by default) hangs at `quote>` or reaches `sprint.sh work` as arguments.
- Decided: the emitted command spells out `SPRINTBIAS_MODE=exec`, because emit mode is chosen by the agent session's environment and the command must run exec's path there; the flag adds no mode switch of its own.
- Decided: while a member is unlanded, the command adds no check of its own: the pool's launch rule (Depends on, then #976's `_plan_test_hold`) holds the test task and the run's close names each member in its `(needs: …)` line.
- Decided: an emit queue with only test tasks prints the command block with no `sprintbias_run -p` prompt, so no worker or breaker prompt reaches the agent.
- Decided: the emit run's breaker step skips the test task by construction: it is never in the worker list the breaker step applies to.

### Edges found
- Red path: `_plan_test_joined` added each fix task to the pool inside its read loop, before the branch; under the flag that left a phantom "launch cap reached" line and a skipped count, so the pool add is skipped there too.
- Fix tasks land in backlog/; the agent's next `work plan N` emit run starts them through plan start and lists them ahead of the test task's command (tested).
- Again and after: a test task in doing/ under another live work run — the command ran its tests anyway (plain `work <id>` refuses it); now it names the run in flight (fixed, tested).
- Again and after: a test task moved back to backlog/ — the command said "the plan's tests already passed"; now it says they have not run and names `./sprint.sh work plan N` (fixed, tested).
- Round trips: the emitted line pasted into interactive zsh — the trailing `# plan 1's …` note left the shell at `quote>`; the note now sits on its own line (fixed, tested).

### Tests
- `bash docs/tests/test-work-plan-close.sh` — 176 passed, 0 failed. New Test 17 guards: the test task never reaches a worker subagent or breaker in emit mode; it is listed last as one command; with only it queued, no worker/breaker prompt; the command holds it on unlanded members (naming #101) without building them; red, it files a fix, keeps the test task in next/ and names `./sprint.sh work plan 1`; the next emit run lists the fix then the command; green lands it in review/; a recording stub CLI shows zero calls throughout; the flag refuses a non-test task.
- `bash docs/tests/test-consequences.sh` (reads the emit report) — 72 passed. `bash docs/tests/test-commands.sh` — every command surfaced.

### Rules checked
- Each Done when line names its targeted test — pass (docs/tasks/review/971-emit-mode-runs-a-plan-s-test-task-through-the-harn.md:9)
- Each check fails when the behavior breaks — pass; the breaker cases fail on the pre-fix code (docs/tests/test-work-plan-close.sh:488)
- Each test sets up what it needs — pass (docs/tests/test-work-plan-close.sh:391)
- Each test case names the failure it guards — pass (docs/tests/test-work-plan-close.sh:492)
- Edge cases, round trips — fail, fixed (docs/sprintbias/scripts/work-emit.sh:37)
- Edge cases, again and after — fail, fixed (docs/sprintbias/scripts/work-lib.sh:691)
- Each Decided: line holds up against the sources of truth — pass (docs/sprintbias/scripts/work-lib.sh:700)

### Outside failures
- `bash docs/tests/test-policy.sh` — expected: lib.sh comment blocks are 1-3 line contracts; actual: lib.sh:1453 (8 lines, `sprintbias_suite_parts`), lib.sh:1581 (5), lib.sh:3439 (4) fail the check (lib.sh is not in this task's files) → #994
```
bash docs/tests/test-policy.sh 2>&1 | grep -A3 'FAIL:'
```

### Files changed
- docs/sprintbias/scripts/work-emit.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/tests/test-work-plan-close.sh
- CHANGELOG.md


**Breaker**: 15 cases tried · 3 fixed · 1 filed · $1.47

**Proof**: 2026-12-15 · bash docs/tests/test-work-plan-close.sh · pass

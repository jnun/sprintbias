# Task 738: The run's Cost line counts only real AI sessions

**Feature**: none
**Created**: 2026-11-29
**Plan**: 52
**From plan**: none
**Depends on**: none
**Dependents**: 737
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-cost.sh
**Refined**: 0
**Reworked**: 0

## Problem

The Cost line reports the wrong totals. A three-hour run once showed hundreds of AI hours. The line also leaves out rework, the cost that matters most. One honest line per run shows whether work is getting faster.

## Done when (automated)

- [x] The Cost line counts only the AI sessions its own run launched. A session started by a command an AI session runs (a test suite with a stub CLI, a nested `chat`, `crew` or `profile`) writes nothing into the run's journal. A three-hour run with two jobs shows about six AI hours or less. `bash docs/tests/test-work-cost.sh`
- [x] The sessions this run's own steps start (worker, resume, repair, polish, breaker, plan-start gate) still count, in a plain `work` run and in a `work plan:N` pipeline run. `bash docs/tests/test-work-cost.sh`
- [x] A plan run's Cost line ends with `· N fix tasks`: the tasks in plan N that carry a `**Fixes**: #M` field, read from the task files. A queue run with no plan prints no fix-task count; a plan with none prints `· 0 fix tasks`. `bash docs/tests/test-work-cost.sh`
- [x] The `run_cost` journal event carries the fix-task count, and `status`'s Last run line shows it. `bash docs/tests/test-work-cost.sh`
- [x] The command surfaces stay in step. `bash docs/tests/test-commands.sh` and `bash docs/tests/test-run-journal.sh`

## Signoff (human)

## Notes

> **Context from chat (task 759, now 785–787):** Task 786 (from 759) narrows crew: a crew lead given `plan:N` now routes only the tasks that need a member's power (it sets **Crew** on them) and starts `work plan:N` for the rest. Crew runs therefore go through `work`, and this Cost line has to count them as well. The fix-task count should include a plan whose tasks were split between crew members and the work pool, reading from the task files as Done when says. Tasks `work` leaves to the crew (**Crew** set) are sessions this run did not launch, so they stay out of its AI-hours count.

- Found in review: the run journal of 2026-12-02 (`docs/tmp/run-work-20261202-090307-pipeline42317*.jsonl`) logged 571 sessions in 57 minutes. Most came from commands the workers ran: `profile` 171, `chat-folder` 132, `chat` 68, `crew` 63, `plan-think` 54. Those commands inherit `SPRINTBIAS_RUN_JOURNAL`. Most of them are test suites that use a stub CLI.
- Decided: the run's journal stops at the AI session it launches, so a command run inside an AI session gets its own journal (or none), because fixing it at the source covers every command at once, while filtering in the reader would miss new ones.
- Decided: a fix task is a plan-N task with `**Fixes**: #M`, the same rule `plan check` uses (`plan-check.sh`, lib.sh `SPRINTBIAS_IDX_FIX_PAIRS`). Count it in every folder, done/ included, so the count reflects all the rework the plan caused.
- Consequence: a plan run's Cost line and `status`'s Last run line gain `· N fix tasks`, and `run_cost` gains a `fix_tasks` key, was none, because rework is the cost that shows whether work is getting faster.
- Decided: tasks that `work` leaves to the crew (**Crew** set) count toward the plan's fix tasks but add no AI time, because this run did not launch their sessions.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/help/work.md
docs/tests/test-work-cost.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/help/work.md, docs/tests/test-work-cost.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-pipeline.sh, docs/sprintbias/scripts/status-task.sh, docs/tests/test-run-journal.sh
**Sources:** `docs/sprintbias/lib.sh` (run journal, cost reader and Cost line), `docs/sprintbias/scripts/work.sh` and `pipeline.sh` (where the run's journal is set and the line printed), `docs/sprintbias/help/work.md` (the Cost line people read)
**Standards:** `docs/sprintbias/guides/build.md` → ## Docs in step (help and changelog move with the line). `docs/sprintbias/guides/test.md` → ## Edge cases (empty, nested, plan vs queue run).
**Terms:**
- **fix task**: None. It is not in the glossary. This task uses `plan check`'s meaning: a task with `**Fixes**: #N`.
**Conflicts:**
- `help/work.md`'s Cost example has no fix-task count. → The example gains one for a plan run.

## Questions

**Status: READY**

### Already complete
- `sprintbias_run_cost`, `sprintbias_cost_line`, `sprintbias_cost_report` and `sprintbias_cost_last` in `docs/sprintbias/lib.sh` read the run's journals and print and store one Cost line. `test-work-cost.sh` Test 6–8 covers them.
- `work.sh` exports `SPRINTBIAS_RUN_JOURNAL`, and `pipeline.sh` sums each round's journal.
- Defect: the exported variable reaches every command an AI session runs, so stub-CLI test runs and nested commands land in the real journal. A real run logged 571 sessions and 4h46m of AI time in 57 minutes of wall time.
- No fix-task count exists yet.

### Remaining work
- Keep the run journal out of the AI sessions it launches, so only the run's own steps journal into it. Prove it with a stubbed worker that starts a nested journaled command.
- Count the plan's `**Fixes**` tasks from the task files. Put the count on the Cost line, in `run_cost` and in status's Last run line.
- Update `help/work.md`'s example and add a CHANGELOG `### Fixed` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The run's journal now stops at each AI session it launches, so nested commands journal on their own, and a plan run's Cost line, `run_cost` and status's Last run line carry the plan's fix-task count.

Tests run: `bash docs/tests/test-work-cost.sh` (78 passed), `bash docs/tests/test-run-journal.sh` (77 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-policy.sh` (one failure, see below).

### Decided
- Decided: fixed help/work.md's sample Cost line now shows the waiting split ("3m waiting (1m shared files, 2m dependencies) · 1 fix task"), with the budget sentence trimmed to keep the page at 1098 of 1100 words,, because sprintbias_cost_line always prints the split when waiting is above zero, so the sample was a line no run prints
- Decided: fixed help/work.md's sample Cost line shows the waiting split (`3m waiting (1m shared files, 2m dependencies)`), and its budget sentence is three words shorter to keep the page under 1100 words, because the runner never prints waiting above zero without its split; `bash docs/tests/test-work-cost.sh`.
- Decided: fixed help/work.md keeps the blank line between the sign-off example and the next paragraph, because the edit glued "A second AI CLI crash…" onto the indented example in the printed help
- Decided: `_sprintbias_session` (lib.sh) unsets `SPRINTBIAS_RUN_JOURNAL` for the AI process it launches and restores it after, because every AI session in every command goes through that one function, so the cut covers all nested commands at once; the run's own shell-started steps (polish, plan start, breaker, each round's work.sh) still inherit the journal.
- Decided: `sprintbias_plan_fix_count PLAN` reads every task folder's files with one awk (portable, no gawk `ENDFILE`), matching a task's first `**Plan**:` value and a `**Fixes**:` line holding `#<digits>`, because that is plan check's rule and done/ counts the plan's full rework.
- Decided: `sprintbias_cost_report` takes the plan id as its second argument (empty for a queue run); `work.sh` passes `PLAN_ID`, `pipeline.sh` `SCOPE_PLAN`, because both are the run's scope and the reader stays one function.
- Decided: one fix task reads `· 1 fix task`, because the line already singularizes rerun, session and repair round.
- Consequence: a plan run's Cost line and `status`'s Last run line gain `· N fix tasks`, and `run_cost` gains a `fix_tasks` key, was none, because rework is the cost that shows whether work is getting faster.
- Decided: tasks `work` leaves to the crew add no AI time and count toward the fix tasks with no extra code, because the count reads task files and the crew's sessions never journal into this run.

### Edges found
- nested: a command an AI session runs that sources lib.sh and journals (test suites on a stub CLI, nested chat/crew/profile) now writes `docs/tmp/run-<cmd>-*.jsonl`, apart from the run.
- empty: a plan with no fix tasks prints `· 0 fix tasks`; a queue run prints none and `run_cost` has no `fix_tasks` key.
- portability: macOS awk has no `ENDFILE`; the count flushes on `FNR == 1`.

### Tests added
- `test-work-cost.sh` Test 6b guards the nested-session cut (a stub hook makes each worker start a journaled 10-hour nested session; with the unset removed, 4 checks fail: ai_s 36000/72000), the plan run's polish still counting, the fix-task count on the Cost line, `run_cost` and status, singular, and the queue/no-fix cases.

### Assumptions
- A real `work plan:N` run's AI time now reads close to wall time × jobs (Signoff).

### Notes for others
- `test-policy.sh` fails "help/*.md + _registry at most 11000 words" (11083). It was already over (about 11074) from the concurrent help trims in this checkout; this task adds 9 words to `help/work.md`'s sign-off example.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/help/work.md
- docs/tests/test-work-cost.sh
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-work-cost.sh · pass

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed

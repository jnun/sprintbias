# Task 686: Small tasks that share files run in one worker session

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 683
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-person-only.sh
**Refined**: 0
**Reworked**: 0

## Problem

Each task gets a fresh worker session, and each session re-reads the
project map, `build.md`, `test.md` and `audit.md` before it starts. For small
tasks that is most of the cost: in plan 45, #659 took 1.2 minutes and #655
2.7. Small tasks that touch the same files also take turns under the
shared-file rule, so they wait in line for a fresh session each.

## Done when (automated)

- [x] The gate writes `**Size**: small` near the top of a READY task it
  judges small, with a **Touching:** line in its ## Grounding naming the
  files it expects the work to change; a stub gate case shows both, and a
  task it does not judge small gets neither field changed
  (`bash docs/tests/test-person-only.sh`, a new stub-gate case; the prompt
  stays under its word cap, `bash docs/tests/test-policy.sh`).
- [x] Tasks in one run that carry `**Size**: small`, are runnable at launch
  and share a **Touching:** file are worked in one session, one after
  another, each landing with its own Proof line, on the sequential path and
  under `--jobs N` (`bash docs/tests/test-work-parallel.sh`, a new case per
  path).
- [x] A batched task that fails does not hold back the others: they land,
  and it is left in `doing/` with a resume line, as today
  (`bash docs/tests/test-work-parallel.sh`).
- [x] A batch stays small: at most 4 tasks, and a task without
  `**Size**: small` never joins one; edge cases, one check each: no small
  task (empty: today's one task per session), one small task (one: a normal
  session), six small tasks on one file (many: a batch of 4, then 2), a task
  with `**Size**:` blank or another word (malformed: not small), a small
  task that depends on another task in the batch (waits for it to land and
  runs in a later session), a resumed run with a batch member left in
  `doing/` (again: it resumes alone) (`bash docs/tests/test-work-parallel.sh`).
- [x] The run journal names each batch once (`task_started` for every member
  carries the same `batch` key) so the cost line counts one session for it
  (`bash docs/tests/test-work-parallel.sh`).
- [x] On a stub plan of small shared-file tasks, sessions started drop, shown
  by the cost line (#683) before and after, recorded under ## Completed
  (`bash docs/tests/test-work-pipeline.sh`).
- [x] `DOCUMENTATION.md` names `**Size**: small` with the other task fields
  and `help/work.md` says small tasks that share a file run in one session
  (`./sprint.sh validate --commands`, `./sprint.sh validate --docs`).

## Signoff (human)

- [ ] On a real plan with a few small tasks on one file, the batched
  session's log reads as one worker doing each task in turn, and each
  task's ## Completed reads as its own.

## Notes

- Consequence: a task can carry `**Size**: small`, written by the gate, and
  small tasks that share a file are worked in one session, was none (one
  fresh session per task), because the gate already reads the task and the
  code, and a session's start-up re-reading of the map and guides is most of
  a small task's cost.
- Decided: the gate also writes the **Touching:** line for a task it marks
  small, because batching needs the shared file known before any worker
  starts; today only the worker writes it, once it runs. #621 (shared files
  before a Touching line) widens what overlaps later and is not a
  prerequisite.
- Decided: batching runs on the sequential path too, because plain `work`
  and the pipeline run sequentially by default (`PARALLEL=0` in work.sh), so
  pool-only batching would miss the common run.
- Decided: a batch is formed at launch from tasks runnable at that moment;
  a member whose **Depends on** names another member waits for a later
  session, because a dependent starts only once its prerequisite has landed.
- Decided: each member still goes through its own landing steps (proof,
  checks, breaker) after the session, and a member that ends without
  ## Completed gets the usual one resume alone, because landing and routing
  stay per task; only the worker session is shared.
- Decided: the cap is 4 tasks per batch, so one session never runs long
  enough to need a handoff.

## References

- docs/sprintbias/scripts/work.sh (`_try_launch` pool, sequential loop, `_work_task`, `_task_prompt`, `_overlaps_running`, `_files_overlap`)
- docs/sprintbias/scripts/gate-lib.sh (the gate prompt and its verdict contract)
- docs/sprintbias/lib.sh (`sprintbias_declared_files`, `sprintbias_parallel_rule`)
- docs/tests/test-work-parallel.sh, docs/tests/lib-work-stub.sh
- docs/tasks/next/683-every-work-run-ends-with-one-cost-line-wall-time-a.md

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual: task fields, work), `docs/sprintbias/help/_registry` (command catalog: work's help), `docs/guides/running-tests.md` (how we prove work), `CLAUDE.md` (## Human-owned actions)
**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/lib.sh, docs/tests/test-work-parallel.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-person-only.sh, docs/tests/lib-work-stub.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, CHANGELOG.md
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding (each call is a Decided line); `CONTRIBUTING.md` → Making a change, step 3 (a prompt fragment in lib.sh carries its output contract and a `sprintbias_policy` line; `docs/tests/test-policy.sh` word cap); `docs/sprintbias/guides/test.md` → ## Edge cases (the batch cases).
**Terms:**
- None.
**Conflicts:**
- The task needed shared files known before work, but **Touching:** is written by the worker once it runs (lib.sh `sprintbias_parallel_rule`) → the gate writes it for small tasks (Notes).
- The original Done when proved batching only in the parallel test, but `work` runs sequentially by default → batching covers both paths (Notes).
- #685 removes the per-task audit and #684 changes how a session's result is read; both touch `_post_land` and the worker prompt → this task keeps landing per task and builds on whichever has landed; no order beyond #683 is needed.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- No `Size` field is read or written anywhere in docs/sprintbias (grep).
- work.sh starts one `_work_task` session per task (`_try_launch`, sequential loop); `_overlaps_running` only holds tasks that share a **Touching:** file apart, it never groups them.
- The gate prompt (gate-lib.sh) writes Sources/Standards/Terms/Conflicts in ## Grounding, no **Touching:** line.

### Remaining work
- Gate: judge small, write `**Size**: small` and a **Touching:** line for those tasks.
- work.sh: form batches (small, runnable, shared file, cap 4) on both paths; one session prompt over the members in order; per-member landing, routing and resume.
- Journal: a shared `batch` key on members' `task_started`, so #683's cost line counts one session.
- Tests for each Done when case; cost line before/after under ## Completed; DOCUMENTATION.md and help/work.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: Small tasks (`**Size**: small`, written by the gate with a **Touching:** line) that share a file and are runnable together now run in one worker session, at most 4, on the sequential path and under `--jobs`. Each lands and routes on its own, and their `task_started` events share a `batch` key.

Tests run: `bash docs/tests/test-work-parallel.sh` (173 pass, new sections 15 and 15b), `bash docs/tests/test-work-pipeline.sh` (new Test 7 passes), `bash docs/tests/test-person-only.sh` (102 pass, new stub-gate case), `bash docs/tests/test-policy.sh` (206), `bash docs/tests/test-manual-lean.sh` (66), `./sprint.sh validate --commands` and `--docs` clean. Neighbor suites are listed under ## Test log.

Cost line on the stub plan of four small tasks on `src/same.sh` (`test-work-pipeline.sh` Test 7, `work plan 1 --no-break`): before, `AI in 4 sessions`; after, with `**Size**: small`, `AI in 1 session`.

### Decided
- Decided: fixed the journal's event list in lib.sh (the documented schema the manual points to) left out task_started's batch key and routed's rc and decision keys; added them, plus a check that the list names every key the code writes,, because readers rely on the list
- Decided: the journal's event list in lib.sh names `task_started`'s `batch` key (and `routed`'s `rc`, `decision`), because the list is the documented schema and left them out; `bash docs/tests/test-run-journal.sh` now checks every key the code writes.
- Consequence: a task can carry `**Size**: small`, written by the gate, and small tasks that share a file are worked in one session, was none (one fresh session per task), because the gate already reads the task and the code, and a session's start-up re-reading of the map and guides is most of a small task's cost.
- Decided: a batch member must still sit in next/, be runnable, and share a **Touching:** file with the batch's first task (not with any member), because a chain of overlaps would pull unrelated files into one session.
- Decided: under `--jobs` a batch is one pool job holding one slot. Its members' landing steps run in that job, one after another, after the session, and the parent prints and routes each member in order. A batch of 4 would otherwise start 4 landing jobs and break the `--jobs` cap on concurrent AI runs.
- Decided: a member that ends without ## Completed gets its one resume alone, into its own log, and is routed from that log's outcome. Other members are still read from the batch log, so one member's resume never changes another's outcome.
- Decided: the batch prompt prints the rules once and each task's own `Task file:` block in order, and says the batch mates in doing/ are the agent's own, because `sprintbias_parallel_rule` lists every other doing/ task as another agent.
- Decided: a batch shares one WORK_TIMEOUT and uses the generic handoff (land what is done, write notes in each unfinished file), because 4 small tasks keep the session well under either.
- Decided: the journal's `batch` key is the members' ids joined by `+` (e.g. `601+602+603`), and the batch's one session is journaled under its first task, so `sprintbias_run_cost` counts one session with no reader change.
- Decided: `**Size**:` reads small case-insensitively with spaces trimmed (` Small ` is small); blank or any other word is not small.
- Decided: work.sh stays under its 2900-line cap (2899) by shortening four long comments (template scrub, landing steps, `_run_task`) and merging a duplicated `_run_completed` check in the pool, with no behavior change.

### Assumptions
- A real worker given four task blocks works them in order and lands each before the next, as the prompt asks. The stub does this, and the plan's human test checks it on a real plan (## Signoff).

### Edges found
- Empty: no small task → one session per task. One: a lone small task → a normal session with no batch key. Many: six on one file at `--jobs 2` → a batch of 4, then 2.
- Malformed: `**Size**:` blank or `medium` → not batched; ` Small ` → batched. A small task on another file → not batched.
- Dependent: a member whose **Depends on** names another small task waits for a later session. Again: a small task left in doing/ resumes alone.
- Failure: a member whose worker fails (session error) stays in doing/ with `Resume: ./sprint.sh work <id>` while the others land; one that ends clean without ## Completed resumes once alone, then stays in doing/ incomplete.
- Neighbors: launch order ranks by chain and files, so a batch's first task is not always its lowest id (the tests sort ids). Under `--jobs`, running `_work_task` with errexit on inside the pool job turned a WORK_TIMEOUT 124 into exit 1. The pool job now runs `_work_batch ... || exit $?`, the same errexit-off form `_seq_run` already uses.

### Test log
- `bash docs/tests/test-work-parallel.sh`: "a run ends with the result line, then Next" failed. #683's `▸ Cost:` line now sits between `▸ Done:` and `Next:`. Fixed in the test, which now checks all three lines.
- `bash docs/tests/test-work-parallel.sh`: s7b "it stays in doing/, failed" failed, with Reason `run ended error (exit 1)` instead of the timeout. Cause and fix: see the errexit edge under ### Edges found.
- `bash docs/tests/test-work-parallel.sh`: s1 "101's breaker output is shown" failed once. The breaker line read `not run (no result …)`, from #684's in-progress lib.sh change. A later run passed (173/173).
- `bash docs/tests/test-person-only.sh` and `bash docs/tests/test-work-pipeline.sh`: the plan start cases failed ("agent member reached next/", "every task landed", "the gate's grounding resume"). #684's in-progress gate now routes by a fenced JSON result the stubs did not emit. The person-only stub's gate reply now ends with that result, which older code ignores (102/102). The pipeline stub is left to #684, the lower id, which owns the session-result contract; I sent its session this list. My Test 7 there passes.

- Neighbors, run at once: `test-work-resume.sh` (140), `test-run-journal.sh` (76), `test-dep-work.sh` (111), `test-live-progress.sh`, `test-lib-unused.sh`, `test-no-stale-refs.sh`, `test-session-handoff.sh`, `test-polish-routing.sh`, `test-status-feedback.sh` (136) and `test-agents.sh` pass. `test-work-landing.sh` failed its Ctrl-C cases ("work took 124s to end") with 11 suites running together, as #683 logged; alone it passes 197/197.
- Proof runs `test-work-parallel.sh`, `test-person-only.sh` and `test-policy.sh`. `test-work-pipeline.sh` stays red on its plan-start cases until #684 updates its stub (Test 7, this task's case, passes).

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/tests/lib-work-stub.sh
- docs/tests/test-work-parallel.sh
- docs/tests/test-work-pipeline.sh
- docs/tests/test-person-only.sh
- CHANGELOG.md

**Proof**: 2026-11-27 · bash docs/tests/test-work-parallel.sh; bash docs/tests/test-person-only.sh; bash docs/tests/test-policy.sh · pass

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed

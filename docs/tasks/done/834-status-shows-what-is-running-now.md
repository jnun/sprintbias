# Task 834: Status shows what is running now

**Feature**: none
**Created**: 2026-12-10
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-status-feedback.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

<!-- sb:hint  2-5 plain sentences at user-story height. -->

An agent can start a work or ship run in the background on the same machine, and the person had no way to see it short of starting a second run and being refused. Status listed every doing/ task as worked by a run, whether that run was alive or long dead.

## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names the test or
     command proving it in backticks (`bash docs/tests/test-login.sh`). An
     example stands for its class (other formats, re-runs, empty input). -->

- [x] `./sprint.sh status` prints **Running now**: the queue work or ship run holding docs/tmp/run.lock, with its plan, start time, pid and held tasks, a single `work <id>` run by its task, or "no work or ship run"; `bash docs/tests/test-status-feedback.sh`.
- [x] Each doing/ task reads `running now` or `no live run → ./sprint.sh work <id> --force`; `bash docs/tests/test-status-feedback.sh`.
- [x] A refused second run names the live run's plan; the lock gains an optional scope field that older three-field locks still read; `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-promote.sh`.

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

- [ ] Start `./sprint.sh work plan N` in one terminal and run `./sprint.sh status` in another: Running now names it.

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

- Decided: reuse the existing lock and run journals (sprintbias_run_holder, sprintbias_task_held_live) rather than a new registry, because they already decide liveness for work and ship.
- Chat, plan and profile sessions take no lock and stay out of Running now.
- Decided: pipeline.sh takes the run lock for a queue run, from its first round through polish, because during plan 59 status read "no work or ship run" through 40 minutes of polish while each round's work.sh lock came and went (`bash docs/tests/test-work-pipeline.sh`).

## References

<!-- sb:hint  Related docs or files, one path per line. -->

sprint.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/status.md

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

## Completed

**Summary**: status shows the live run, its scope and pid, and each doing/ task's live state; run.lock records the plan.

**Files changed**: sprint.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/help/status.md, DOCUMENTATION.md, docs/tests/test-status-feedback.sh, CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-status-feedback.sh · pass

### Edges found
- neighbors: a doing/ task held only by a live crew session made the header read `Running now: work on #N` with no work run; the header now counts work-run holds only, while the task line still reads `running now` (sprint.sh cmd_status, test-status-feedback.sh "a crew session is no work or ship run").
- test gap: the refusal naming the live run's plan and the lock's fourth field had no test (Done when cited test-work-parallel/test-promote, which write three-field locks only); added to test-status-feedback.sh.

### Rules checked
- Prove each Done when case with a test that runs without a person — fail, fixed: plan-scoped refusal and written scope now tested (docs/tests/test-status-feedback.sh:432)
- Each test sets up what it needs — fail, fixed: the new lock cases clear an inherited SPRINTBIAS_RUN_LOCK (docs/tests/test-status-feedback.sh:423)
- Again and after: state left by an earlier version — pass, three-field lock reads and refuses as before (docs/tests/test-status-feedback.sh:428)
- Keep each source of truth in step — pass, help and manual describe Running now (docs/sprintbias/help/status.md:19, DOCUMENTATION.md:199)
- Log user-facing changes — pass (CHANGELOG.md:14)
- Record each call as a Decided: line — pass, reuse of run_holder/task_held_live holds up (docs/sprintbias/lib.sh:2287)

**Breaker**: 17 cases tried · 1 fixed · 0 filed — old three-field lock, plan-scoped refusal, ship plan holder, dead and reused pids, empty lock, many doing/ tasks, status from a subfolder, written lock fields, crew-only hold (fixed: header no longer calls it a work run). Neighbors test-work-parallel.sh (267) and test-promote.sh (290) pass. · $1.03

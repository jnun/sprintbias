# Task 968: The run journal records each landing step with its time and result

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-run-journal.sh
**Refined**: 0
**Reworked**: 0

## Problem

The run journal (`docs/tmp/run-work-*.jsonl`) records sessions, starts, waits, landings and cost, but none of the landing steps where a run's time goes: Proof, its repair round, Checks, Files, Breaker. Two audits on 2026-12-14 (a client's iOS plan run and plan 75 here) had to read worker logs by hand to find a 13-minute proof, a repair round that changed nothing and a duplicate proof. Every landing step's result line already passes through `_step_line` (`work.sh`); `_step` (Proof, Checks, Breaker) also knows its time.

## Done when (automated)

Delivers plan 76's Goal: the journal records each landing step with its time and result.

- [x] Each landing step result line writes one `step` event: task, step (`proof`, `checks`, `breaker`, `files`, `new files`), result (`pass`, `findings`, `held`, `skipped`, `timed out`), seconds; a step skipped before it runs (no function), and the Files and New files steps, write theirs with seconds 0. `bash docs/tests/test-run-journal.sh`
- [x] The event list beside `sprintbias_journal` in `lib.sh` names `step` and its keys, so the round-trip check stays green. `bash docs/tests/test-run-journal.sh`
- [x] A fixture with a proof repair round journals two proof events in order (findings, then the second result) around the repair session's `session_ended` with step `repair`, so a repair that changed nothing reads as two equal results. `bash docs/tests/test-run-journal.sh`
- [x] A step that times out (rc 124) journals result `timed out` with its seconds, and a journal that cannot be written leaves the step's result line and the landing unchanged. `bash docs/tests/test-run-journal.sh`
- [x] `status`'s Last run line is unchanged, so the journal grows and nothing reads it differently yet. `bash docs/tests/test-run-journal.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: the event is written once, where `_step_line` prints the result line, because every landing step (Files and New files in `work-lib.sh` too) passes through it and a second call site would drift; `_step` hands it the seconds and the true result (`timed out` for rc 124), the others give 0.
- Consequence: the run journal gains a `step` event (task, step, result, seconds), was none, because a run's landing time is otherwise readable only from worker logs.
- Decided: the plan's test task's Proof line (printed straight through `_step_line` in `_post_land`) journals `pass` with seconds 0 like any other step, because it falls out of the one call site.
- Decided: a journal write failure changes nothing, because `sprintbias_journal` already swallows write errors and returns 0; the test proves it with an unwritable journal path.
- This is the record step of a feedback loop: a later task reads these events at run end to name waste (a repair round that changed nothing, a proof longer than the build).
- Source: audits of mindoverlabs' and SprintBias' live runs, 2026-12-14.

## References

docs/sprintbias/scripts/work.sh (`_step`, `_step_line`, `_proof_step`)
docs/sprintbias/lib.sh (`sprintbias_journal`, the `: <<'EVENTS'` list)
docs/sprintbias/scripts/work-lib.sh (`_files_line`, `_new_step`)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/tests/test-run-journal.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/proof.sh, docs/tests/lib-work-stub.sh

**Sources:** `DOCUMENTATION.md` (manual; points at the event list beside `sprintbias_journal`), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change (one call site, no drift); `docs/sprintbias/guides/test.md` → ## Edge cases (timeout, unwritable journal, skipped step)
**Terms:**
- None.
**Conflicts:**
- The Notes said every landing step passes through `_step`; Files and New files print through `_step_line` in `work-lib.sh` only → the event is written at `_step_line`, and Done when names those steps' seconds as 0.

## Questions

**Status: READY**

### Already complete
- `sprintbias_journal` (`lib.sh`) appends events and swallows write errors (returns 0), so a failed write already leaves landing untouched.
- `_step` (`work.sh`) already knows label, rc (0/1/2/124) and the time limit, and the repair round's session already journals `session_ended` with step `repair`.
- The Last run line (`sprintbias_cost_line` path in `lib.sh`) reads only `run_cost`, so a new `step` event cannot change it.
- No `step` event exists yet: grep finds no `sprintbias_journal step` call.

### Remaining work
- Time each `_step` run (`SECONDS`) and write one `step` event from `_step_line` with task, step (lowercased label), result (`timed out` for rc 124) and seconds; Files, New files and skipped steps write seconds 0.
- Name `step` and its keys in the `EVENTS` list in `lib.sh`.
- Extend `test-run-journal.sh`: a stubbed landing with a proof repair round (proof findings, `session_ended` step `repair`, proof again, in order), a timed-out step, an unwritable journal, a skipped step, and an unchanged Last run line.
- One `### Added` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Each landing step result line now writes one `step` event (task, step, result, seconds) to the run journal from `_step_line`, with `_step` handing over its time and `timed out` for rc 124.

### Decided
- Consequence: the run journal gains a `step` event (task, step, result, seconds), was none, because a run's landing time is otherwise readable only from worker logs.
- Decided: the event is written once, in `_step_line`, as the Notes chose; `_step_line` takes two optional arguments (seconds, journal result) that only `_step` passes, so Files, New files, a step that did not run and the plan's test task's Proof line write seconds 0.
- Decided: the task name comes from the caller's `name` (every landing caller holds it as a local), because threading it through all fifteen call sites would change every line for one value.
- Decided: the Test runs line writes no `step` event, because it already journals its own `test_runs` event and its result (`counted`) is not one of the step results.
- Decided: the step name is the label lowercased (`new files` keeps its space), matching the result line people read.

### Edges found
- Files step: with no ### Files changed, `_files_step` prints no result line, so it journals nothing; the fixture names a file so Files runs.
- Unwritable journal: `SPRINTBIAS_RUN_JOURNAL` is not passed to the session, so the stub makes every `docs/tmp/run-*.jsonl` read-only mid-run; the step lines and the landing match a writable run.
- Timeout: rc 124 prints `skipped — timed out after Ns` and journals `timed out` with the seconds it ran.
- Malformed (no result): a breaker session that ended without its JSON result (**Breaker**: not run (no result, …)) printed `✓ Breaker: pass` and so journaled `pass`; `_step_breaker` now returns 2 for a `not run` line, so it reads `· Breaker: skipped — not run …` and journals `skipped` (fixed; section 4b guards it).
- Not this task's files: `docs/ideas/crew-lands-through-the-harness-and-becomes-the-tea.md` and `docs/ideas/work-splits-a-plan-into-lanes-that-build-in-parall.md` (both created 2026-12-15 10:20, about crew and parallel lanes) were written outside this session; they are kept work of their author, so they stay in `docs/ideas/`, unlisted here and unmoved.

### Checks run
- `/bin/bash docs/tests/test-run-journal.sh`: 122 passed, 0 failed (section 4b new; the key round trip now names step, result, seconds).
- With the journal call commented out: 5 checks fail.
- Neighbors on the same journal: `test-work-cost.sh` (41/0), `test-work-cost-plan.sh` (37/0), `test-work-cost-rounds.sh` (6/0).
- Breaker: `test-run-journal.sh` 124/0 (2 new checks fail with the fix reverted); neighbors on the Breaker line `test-work-landing-path.sh` (31/0), `test-work-pipeline-bounds.sh` (23/0), `test-session-result.sh` (45/0), `test-work-parallel.sh` (150/0), `test-work-parallel-plan.sh` (150/0); a `--jobs 2` run journals each task's steps under its own name.

### Tests added
- Section 4b of `docs/tests/test-run-journal.sh` guards the `step` events: a proof repair round journals proof findings, the repair `session_ended`, then proof pass in order; Files and New files write seconds 0; a timed-out Checks step journals `timed out` with its seconds; Breaker off journals skipped with 0; each event's keys; a read-only journal leaves the step lines and the landing unchanged; the Last run line reads the same with the step events removed.

### Files changed
docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/tests/test-run-journal.sh
CHANGELOG.md

### Rules checked
- One call site, no drift (build.md ## Every change, Simplify) — pass (docs/sprintbias/scripts/work.sh:1642)
- Missing result reads skipped (build.md ## Session result) — fail, fixed (docs/sprintbias/scripts/work.sh:1695)
- Keep each source of truth in step (build.md ## Every change) — pass (docs/sprintbias/lib.sh:2328)
- Each check fails when the behavior breaks (test.md ## Proving work) — pass (docs/tests/test-run-journal.sh:324; fails with the fix reverted)
- Each test sets up what it needs, runs in seconds (test.md ## Proving work) — pass (docs/tests/test-run-journal.sh:324)
- Edge cases: again, empty/malformed, neighbors (test.md ## Edge cases) — pass (docs/sprintbias/scripts/work.sh:1640)

**Breaker**: 9 cases tried · 1 fixed · 0 filed · $1.44

**Proof**: 2026-12-15 · bash docs/tests/test-run-journal.sh · pass


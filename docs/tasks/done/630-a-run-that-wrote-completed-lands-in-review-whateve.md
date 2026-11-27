# Task 630: A run that wrote ## Completed lands in review, whatever its exit

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: 634, 635, 636
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh, docs/tests/test-status-feedback.sh, docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

`work` marks a task failed whenever the worker's session exits non-zero, even
when the worker already wrote `## Completed` and its tests pass. Task 478 was
built, tested and written up, then reported as `1 failed` with a hint to
`work 478` again, which would redo finished work. A person reading the summary
sees failure where there is a finished task waiting for review.

## Done when (automated)

- [x] A run that exits non-zero (crash, time limit, killed) after writing
  `## Completed` moves the task to `review/`, counts it as completed in the
  summary, and adds one `## Outcome` note naming how the session ended
  (`bash docs/tests/test-work-resume.sh`, one case per exit kind).
- [x] If its **Tests** fail when `work` runs them after such an exit, the task
  stays in `doing/` as failed and the next step names the failing script, so
  an unproven task never reaches `review/` (`test-work-resume.sh`).
- [x] A run that exits non-zero with no `## Completed` keeps today's behavior:
  failed, with the resume hint (`test-work-resume.sh`).
- [x] `status` and `plan check` show such a task as waiting for review, not
  failed (`bash docs/tests/test-status-feedback.sh`, `bash docs/tests/test-plan-lifecycle.sh`).

## Signoff (human)

- None — every outcome is proved by the stubbed exits in the tests above.

## Notes

- A clean exit with no `## Completed` already gets one resume (`_NUDGE`); keep
  that path as it is.
- Task 478 is the real case: it carried `## Completed` and a
  `**Result**: failed` Outcome from exit 124 (now in
  `docs/tasks/review/478-…`, moved by hand).
- Decided: `_run_completed` (work.sh:2293) accepts any outcome when the file
  has `## Completed`, and a non-clean exit lands only once `_land_proof`
  (work.sh:2071) has written a **Proof** line, because `_land_proof` already
  runs the task's **Tests** in shell; a clean finish keeps landing unproven
  as today.
- Decided: the `## Outcome` note's **Reason** reads `session ended <kind>`
  with kind one of `crashed (exit N)`, `timed out (WORK_TIMEOUT Ns)` or
  `stopped (signal)`, because a person reads how it ended, not a bare code.
  The test stubs each exit (124 for the time limit, 137/143 for a signal, any
  other non-zero for a crash); #636 builds the real time limit on top of this
  and depends on it, so this task does not wait on #636.
- Consequence: a landed task's `## Outcome` can carry **Result**: review (the
  session ended early, the task still landed), was only incomplete, failed,
  budget or blocked, because task 478 set that value by hand and readers in
  doing/ treat any Result as a pause; `_land_completed` strips the Outcome
  block on its doing/ → review/ move today, so the note is written after the
  move.
- Decided: a worker-written **Proof** line counts as proof after a non-clean
  exit, because `sprintbias_has_proof` is the one reading of "proven" and
  `_land_proof` skips a task that already has one.
- Decided: all three landing paths take the change (`_route_result`, the
  parallel pool's `_landing_job` → `_land_completed` hand-off at work.sh:2963
  and :2998, and the single-task path at work.sh:3233), because one rule for
  "completed" must hold however the run was started.
- Decided: when the Tests fail after a non-clean exit, the task is stamped
  **Result**: failed naming the failing script and exit kind, the queue stops
  as for any tool failure (HARD_FAIL), and the resume hint is
  `./sprint.sh work N`, because the file is in its resumable state and the
  worker reads its ## Test log on resume.

## References

docs/sprintbias/scripts/work.sh (`_work_task`, `_run_outcome`, `_run_completed`, `_land_proof`)
docs/tasks/review/478-start-brings-in-word-google-docs-pdf-notes-and-cod.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/tests/test-work-parallel.sh, docs/tests/test-work-resume.sh, docs/tests/test-status-feedback.sh, docs/tests/test-plan-lifecycle.sh, CHANGELOG.md

## Grounding

**Sources:** `docs/sprintbias/scripts/work.sh` (worker runs, routing and landing), `docs/sprintbias/lib.sh` (Outcome readers `sprintbias_outcome_result`, `sprintbias_task_causes`, status why-text), `docs/sprintbias/scripts/proof.sh` (runs a task's **Tests**, writes **Proof**), `docs/sprintbias/scripts/plan-check.sh` (plan member state), `CHANGELOG.md` (user-facing log)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding and landing rules; `docs/sprintbias/guides/test.md` → ## Edge cases (one case per exit kind, again-and-after: a resumed run of the failed-tests case); `docs/guides/running-tests.md` → tiers 0 and 1
**Terms:**
- **landed** — review/ plus a proof line (work.sh `_land_completed` comment; the project glossary has no separate entry).
**Conflicts:**
- `_run_completed` (work.sh:2293) accepts only finished|budget, and `_run_outcome` (work.sh:1886) maps any non-zero exit to `error`, so a crashed run with ## Completed routes to the failed branch (work.sh:2453) → the work changes `_run_completed`'s rule as Decided above; `_run_outcome` keeps reading exit codes as today.
- `_stamp_outcome` (work.sh:305) documents RESULT ∈ incomplete|failed|budget|blocked; this task adds review → recorded as the Consequence above; the comment is updated with it.
- `_land_completed` strips any Outcome on the doing/ → review/ move (work.sh:2321) → the session-ended note is written after the move, so it survives.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `_run_outcome` (work.sh:1886) turns any non-zero exit into `error`; `_run_completed` (work.sh:2293) returns false for `error`, so `_route_result` (work.sh:2370) falls to the `*` branch (work.sh:2449) that stamps failed, sets HARD_FAIL and prints the resume hint — the reported 478 behavior.
- The pool (work.sh:2955–2969) and single-task path (work.sh:3233) gate on the same `_run_completed`, so they fail the same way.
- `_land_proof` (work.sh:2071) already runs **Tests** via proof.sh and writes **Proof** on a pass; reusable as is.
- Readers: `sprintbias_task_causes` (lib.sh ~5815) and plan-check.sh:63 read failed only for doing/ tasks; a review/ task with a Proof line reads landed, so status and plan check need no new code once the task lands — the tests pin it.
- The clean-exit `_NUDGE` resume (`_work_task`, work.sh:1908) is untouched by this change.

### Remaining work
- `_run_completed` accepts any outcome when the file has `## Completed` (not in blocked/).
- After a non-clean exit: run `_land_proof`; with a Proof line, land in review/, count completed, and write `## Outcome` **Result**: review, **Reason**: session ended <kind>, after the move; without one, stay in doing/ stamped failed naming the failing script, next step `./sprint.sh work N`.
- Same rule in the parallel pool and the single-task path.
- `test-work-resume.sh`: one case each for crash, exit 124 and signal exits with ## Completed (lands, counted, note present), failing Tests (stays in doing/, failed, script named), and non-zero exit without ## Completed (failed + resume hint, unchanged).
- `test-status-feedback.sh` and `test-plan-lifecycle.sh`: a review/ task carrying **Result**: review and a Proof line reads waiting for review, not failed.
- `_stamp_outcome` comment lists review; one `### Fixed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `work` now lands a task whose worker wrote `## Completed` even when the session crashed, timed out or was stopped, once its **Tests** prove it, and notes how the session ended; unproven, it stays in doing/ failed and names the failing command.

Tests run: `bash docs/tests/test-work-resume.sh` (140 passed), `bash docs/tests/test-status-feedback.sh` (131 passed), `bash docs/tests/test-plan-lifecycle.sh` (408 passed), plus neighbors test-work-parallel (150 passed), test-work-plan, test-dep-work, test-proof-loop, and `./sprint.sh validate --commands`.

### Decided
- Decided: `_run_completed` reads only the file (## Completed, not in blocked/); the outcome gate moved to `_early_unproven`, because the three landing paths (sequential `_route_result`, the pool's `_landing_job` → `_land_completed`, `work N`) all go through it and `_land_completed` itself, so one rule holds everywhere.
- Decided: the proof gate applies to a task still in doing/; a task the worker moved to review/ itself keeps today's handling (counted, labeled unproven when it has no Proof line), because work never moves a file the worker already landed.
- Decided: a doing/ task held by this stamp is resumed by the three doing/ sweeps (startup, prerequisite, mid-run stall) instead of being routed to review/ as "already has ## Completed", because otherwise the next `work` would land the unproven task; the stamp is recognized by its Reason words (`its **Tests** failed`, `_UNPROVEN_WHY`), defined once.
- Decided: exit kinds — 124 `timed out (WORK_TIMEOUT Ns)` (`WORK_TIMEOUT` with no seconds until #636 sets `SPRINTBIAS_WORK_TIMEOUT`), 130/137/143 `stopped (signal)`, a non-clean outcome with exit 0 (max_turns, no_start) `ended <outcome>`, any other code `crashed (exit N)`, because a person reads how it ended.
- Decided: in the pool, an unproven early end skips the breaker and audits in its background job, because they would work on a task that is not landing.
- Consequence: a landed task's `## Outcome` can carry **Result**: review (the session ended early, the task still landed), was only incomplete, failed, budget or blocked, because readers in doing/ treat any Result as a pause; the note is written after the doing/ → review/ move so `_land_completed`'s strip does not remove it.

### Edges found
- old expectation: test-work-parallel's "failed worker's follow-on" stub wrote ## Completed + Proof and then exited 1, asserting failed; under this rule that task lands, so the failing stub now writes no ## Completed (the test's intent, a failed worker releases nothing, holds).
- again-and-after: a resumed run of the failed-tests case was swept straight to review/ by the startup "already has ## Completed" sweep; fixed with `_held_for_tests` in all three sweeps (test-work-resume Test 2c).
- ordering: function defined after its first top-level use (the startup sweep runs before line ~2300); helper moved beside `_stamp_outcome`.

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/tests/test-work-resume.sh
- docs/tests/test-status-feedback.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-work-parallel.sh
- CHANGELOG.md

### Rules checked
- Done when 1: an early end after `## Completed` lands in review/, is counted, and gets one Outcome note per exit kind — pass (docs/sprintbias/scripts/work.sh:2440-2449, :2402-2407; docs/tests/test-work-resume.sh:175-189 covers 3, 124, 137 and 143, and 124 with `SPRINTBIAS_WORK_TIMEOUT` set)
- Done when 2: failing **Tests** after an early end keep the task in doing/ as failed, name the script, stop the queue, and point to `work N` — pass (work.sh:2333-2351, :2442-2445; test-work-resume.sh 2c)
- Done when 3: an early end with no `## Completed` stays failed with the resume hint, as before — pass (work.sh:2306-2311 is false without `## Completed`, so the old failed branch at :2533 still runs; test-work-resume.sh 2d)
- Done when 4: `status` and `plan check` read a **Result**: review task with a Proof line as waiting for review, not failed — pass (test-status-feedback.sh:194-201, :264-269; test-plan-lifecycle.sh:406-421)
- One rule on all three landing paths — pass (sequential path at work.sh:2440; the pool's background job at :3043-3045 and `_land_completed` at :3073; single-task and queue loop at :3308-3314 through `_route_result`)
- The note is written after the doing/ → review/ move, so `_land_completed`'s strip does not remove it — pass (work.sh:2394, `_note_early_end` called after `move_file`)
- `_stamp_outcome`'s list of results now includes review — pass (work.sh:304-306)
- Again-and-after: the next run resumes a held task instead of sweeping it to review/ — pass (`_held_for_tests` guards all three doing/ sweeps at work.sh:814, :1138, :2776; the test-work-resume.sh 2c resume case)
- Pool: an unproven task skips the breaker and audits — pass (work.sh:3044 skips `_post_land`; `_audit_launch` needs the file in review/, :2131-2133)
- The clean-exit `_NUDGE` resume is untouched — pass (`_work_task` and `_run_outcome` are not in the diff)
- Helper defined before its first use at top level — pass (`_held_for_tests` at work.sh:320, startup sweep at :814)
- Policy wording names how the session ended, not a bare exit code — pass (`_ended_kind`, work.sh:2319-2326)
- CHANGELOG has one `### Fixed` bullet in plain language — pass (CHANGELOG.md:57)
- The named Tests pass when re-run: test-work-resume 140/0, test-status-feedback 131/0, test-plan-lifecycle 408/0 — pass
- Changed shipped file stays free of `ship.sh`, `src/`, `CONTRIBUTING` and "this repo" — pass (work.sh diff)

**Proof**: 2026-11-18 · bash docs/tests/test-work-resume.sh; bash docs/tests/test-status-feedback.sh; bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-work-parallel.sh · pass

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

- [ ] A run that exits non-zero (crash, time limit, killed) after writing
  `## Completed` moves the task to `review/`, counts it as completed in the
  summary, and adds one `## Outcome` note naming how the session ended
  (`bash docs/tests/test-work-resume.sh`, one case per exit kind).
- [ ] If its **Tests** fail when `work` runs them after such an exit, the task
  stays in `doing/` as failed and the next step names the failing script, so
  an unproven task never reaches `review/` (`test-work-resume.sh`).
- [ ] A run that exits non-zero with no `## Completed` keeps today's behavior:
  failed, with the resume hint (`test-work-resume.sh`).
- [ ] `status` and `plan check` show such a task as waiting for review, not
  failed (`bash docs/tests/test-status-feedback.sh`, `bash docs/tests/test-plan-lifecycle.sh`).

## Signoff (human)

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
- Decided: the `## Outcome` note reads `session ended <kind>` with kind one of
  `crashed (exit N)`, `timed out (WORK_TIMEOUT Ns)` or `stopped (signal)`,
  because a person reads how it ended, not a bare code; #636 supplies the
  time-limit exit.

## References

docs/sprintbias/scripts/work.sh (`_work_task`, `_run_outcome`, `_run_completed`, `_land_proof`)
docs/tasks/review/478-start-brings-in-word-google-docs-pdf-notes-and-cod.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/tests/test-work-resume.sh, docs/tests/test-status-feedback.sh, docs/tests/test-plan-lifecycle.sh, CHANGELOG.md

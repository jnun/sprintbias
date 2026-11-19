# Task 634: Delete pass on work.sh: one post-landing path

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 629, 630, 633, 636
**Dependents**: 632, 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

After a worker finishes, `work.sh` runs several separate steps on the task:
the breaker, the code audit, the excellence audit, the policy checks with
repair rounds, and the resume nudge, each with its own counters, logs and
failure handling. `work.sh` grew from about 1,950 lines to about 3,300 in a
month. Overlapping steps are where a finished task got reported failed and
where a stuck child went unnoticed; one post-landing path with one way to fail
is easier to trust and cheaper to read.

## Done when (automated)

- [ ] A finished task goes through one post-landing function that runs its
  steps in a fixed order (proof, then checks, then breaker, then audits as
  set), each step reporting pass, findings or skipped in one shared format
  (`bash docs/tests/test-work-resume.sh` checks the order and the format).
- [ ] Each step's time limit, its log and its rule that it never fails the
  queue live in that one function, not per step (`test-work-resume.sh`, a stub step
  that hangs and one that crashes).
- [ ] Code that only served a step's private retry or counter is removed;
  `work.sh` is at least 20% shorter than at the start, with the before and
  after line counts under `## Completed`.
- [ ] Flags and config that turned these steps on and off still work as the
  help pages say (`./sprint.sh validate --docs`), or are retired across every
  surface when nothing uses them (`./sprint.sh validate --commands`).

## Signoff (human)

## Notes

- Build on 630 (a written `## Completed` lands in review) and 636 (the worker
  time limit); this task folds their new behavior into the single path rather
  than redoing it.
- Today the steps run in two orders: `_route_result` calls `_land_proof`, then
  `_post_land` (breaker, code audit, excellence audit, then `_land_checks`,
  work.sh:1955), while the plan-mode audit starts separately after landing
  (`_audit_launch`, work.sh:2113).
- Decided: checks run before the breaker, because a breaker should attack a
  change that already meets the project's rules, and a check failure resumes
  the worker, which would undo breaker edits made first.
- Decided: the full suite is not a post-landing step, because it runs once
  at plan close (`promote plan:N`, #631).
- The breaker's own time limit (`BREAK_TIMEOUT`) and tree kill stay; share
  them with the other steps instead of copying them.

## References

docs/sprintbias/scripts/work.sh (`_post_land`, `_run_breaker`, `_land_checks`, `_work_task`)
docs/sprintbias/lib.sh (`sprintbias_break_run`)
docs/sprintbias/help/work.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/sprintbias/help/work.md, docs/tests/test-work-resume.sh, CHANGELOG.md

# Task 635: End-to-end harness proof: a stub-CLI plan run survives hang, crash and timeout

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627, 628, 629, 630, 631, 632, 633, 634, 636
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-harness-e2e.sh
**Refined**: 0
**Reworked**: 0

## Problem

Unit tests each prove one piece of the harness, but no test runs a whole plan
the way a person does and checks that it ends clean when things go wrong. The
478 failure came from pieces that each worked alone. One end-to-end test with
a scripted CLI can show that a plan run finishes, reports what happened truthfully,
and leaves nothing running, whatever the agent does.

## Done when (automated)

- [ ] `bash docs/tests/test-harness-e2e.sh` builds a fresh temp project from
  the live `docs/sprintbias/` and `sprint.sh`, files a small plan of five tasks, and
  runs `./sprint.sh plan start` then `./sprint.sh work plan <id>` with a stub
  CLI whose behavior each task names: finishes clean, crashes after writing
  `## Completed`, crashes before it, hangs past `WORK_TIMEOUT` (set to a few
  seconds), and starts a background child that never ends.
- [ ] The run ends on its own, in under 2 minutes, with a summary that matches
  each task's real state: two in `review/`, the others failed or resumable
  with a next step that would not redo finished work (`test-harness-e2e.sh`).
- [ ] No process started by the run remains afterwards (`test-harness-e2e.sh`,
  unique marker).
- [ ] `./sprint.sh status` and `./sprint.sh plan check <id>` afterwards agree
  with the summary (`test-harness-e2e.sh`).
- [ ] The test is part of `run-all.sh` and stays inside the suite's time goal.

## Signoff (human)

- [ ] Run a real `./sprint.sh work plan <id>` on a small plan in a fresh
  install with the real CLI: it ends with no failed or incomplete tasks that
  were really finished, and `ps` shows nothing left from the run.

## Notes

- Decided: the test builds its project from the live `docs/sprintbias/` and
  `sprint.sh`, the way `test-work-resume.sh` builds its sandbox, not with
  `./setup.sh`, because `setup.sh` installs `src/`, which only the
  maintainer's `ship.sh` refreshes, so it would test the last release instead
  of this change.

## References

docs/sprintbias/scripts/work.sh
docs/tests/test-work-resume.sh (stub CLI patterns)
docs/guides/running-tests.md

**Touching:** docs/tests/test-harness-e2e.sh, docs/tests/fixtures/

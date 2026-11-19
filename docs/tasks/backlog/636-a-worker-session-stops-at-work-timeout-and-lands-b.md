# Task 636: A worker session stops at WORK_TIMEOUT and lands by what it wrote

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/sprintbias/help/work.md
**Plan**: 44
**From plan**: none
**Depends on**: 629, 630
**Dependents**: 633, 634, 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh, docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

Nothing in `work` ends a worker session that stops making progress: the
breaker has `BREAK_TIMEOUT`, but a worker runs as long as its agent does. On
2026-11-18 task 478's worker sat 128 minutes in a polling loop and only an
outside exit ended it. A run a person cannot trust to end on its own holds the
whole plan behind one task.

## Done when (automated)

- [ ] A stub CLI that sleeps past `WORK_TIMEOUT` (a few seconds in the test) is
  stopped at the limit with its whole tree gone (`pgrep` on a unique marker
  finds nothing), and `work` prints one line naming the limit
  (`bash docs/tests/test-work-resume.sh`).
- [ ] Stopped after writing `## Completed` with passing **Tests**, the task
  lands in `review/` (the #630 path); stopped before, it stays in `doing/`
  stamped failed, its `## Outcome` reads `timed out (WORK_TIMEOUT Ns)`, and
  the next step is `./sprint.sh work <id>` (`test-work-resume.sh`, one case
  each).
- [ ] `WORK_TIMEOUT` empty reads as 7200 seconds, `0` turns the limit off, and
  any other non-number reads as the default with no error
  (`test-work-resume.sh`, one case each).
- [ ] Each parallel slot gets its own limit: one slot timing out leaves the
  other slots running to their end (`bash docs/tests/test-work-parallel.sh`).
- [ ] `docs/sprintbias/config` and `help/work.md` describe `WORK_TIMEOUT` in
  one place each (`./sprint.sh validate --docs`).

## Signoff (human)

## Notes

- Consequence: a new config key `WORK_TIMEOUT` (seconds, default 7200, 0 =
  off) ends any worker session at the limit, was none (a worker ran
  unbounded), because the Goal promises every run ends on its own.
- Decided: the default is 7200 seconds, because it is three times the
  breaker's 2400 and well past a normal task, so it only ends a session that
  has stopped making progress.
- Decided: the limit reuses #629's process group and `sprintbias_kill_tree`
  (#627) and parses its value with `_sprintbias_break_cap` (lib.sh), because
  one watchdog, one tree kill and one cap parser serve worker and breaker.
- Decided: a timed-out session is one more exit kind on #630's path, so it
  lands by what it wrote, because a finished, tested task must never read
  failed.

## References

docs/sprintbias/scripts/work.sh (`_run_task`, `_work_task`)
docs/sprintbias/lib.sh (`_sprintbias_break_exec`, `_sprintbias_break_cap`)
docs/sprintbias/config
docs/sprintbias/help/work.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/sprintbias/config, docs/sprintbias/help/work.md, docs/tests/test-work-resume.sh, docs/tests/test-work-parallel.sh, CHANGELOG.md

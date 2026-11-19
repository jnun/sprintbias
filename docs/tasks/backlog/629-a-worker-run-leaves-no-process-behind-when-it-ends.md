# Task 629: A worker run leaves no process behind when it ends

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627
**Dependents**: 633, 634, 635, 636
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

When a worker session ends (finishes, crashes, or is stopped), commands it
started in the background keep running. Task 478's worker left a full suite run
that was still going 74 minutes after the session ended, writing to `/tmp` and
competing with the next run for the machine. Leftover processes slow later
runs, make timing-sensitive tests flake, and confuse anyone checking what is
running.

## Done when (automated)

- [ ] After `work` runs a task with a stub CLI that starts a long background
  child (a `sleep` with a unique marker, also one that ignores SIGTERM) and
  then exits, no process with that marker remains once `work` prints its
  summary (`bash docs/tests/test-work-resume.sh`, one case per way the run ends:
  clean exit, crash exit, Ctrl-C to `work`).
- [ ] The same holds for the breaker and for each parallel worker slot
  (`test-work-resume.sh`).

## Signoff (human)

## Notes

- 478's run ended with exit 124 and no time limit in `work.sh` claims it; the
  log's last events are a background task the CLI killed. Find what returned
  124 and record it in `docs/guides/provider-reality.md`.
- Run each worker in its own process group (or session) and kill the group on
  every exit path, sharing one tree-kill helper with task 627.
- Decided: cleanup kills the worker's process group and walks its tree with
  `sprintbias_kill_tree` (#627), because a child the CLI left behind is
  re-parented once the CLI exits, so a `pgrep -P` walk after the exit finds
  nothing, while the group still holds it; `_kill_tree` (work.sh:2476) moves
  onto the shared helper. Whether the CLI's background tasks leave the group
  is recorded in `provider-reality.md`.
- Decided: the time-limit case and its `## Outcome` wording belong to #636
  (the limit) and #630 (the Outcome note), because work.sh has no worker time
  limit today and each line has one home.

## References

docs/sprintbias/scripts/work.sh (`_run_task`, `_work_task`)
docs/sprintbias/lib.sh (`sprintbias_run`, `_sprintbias_break_exec`)
docs/tmp/log-work-478-start-brings-in-word-google-docs-pdf-notes-and-cod-20261118-180605.json
docs/guides/provider-reality.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/tests/test-work-resume.sh, docs/guides/provider-reality.md

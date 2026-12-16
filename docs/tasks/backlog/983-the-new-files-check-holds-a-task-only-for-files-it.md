# Task 983: The New files check holds a task only for files its own session created

**Feature**: none
**Created**: 2026-12-15
**Plan**: 77
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

The landing's New files step (`_new_strays` in `work-lib.sh`) holds a task in doing/ for every untracked file that appeared in the checkout while its session ran, outside `docs/tmp/` and `docs/tasks/`, whoever wrote it. In plan 76's run on 2026-12-15 the person's session wrote two idea files in `docs/ideas/` while #968's batch ran; the step ran a repair session on #968, then held it in doing/ with a reason telling a worker to move those files to a scratch folder the harness deletes. #968's own work was finished and its breaker had passed, and the held #968 (Touching `lib.sh`) then held #970 too. In a shared checkout (the person, other sessions, crew members) any new file can land during a run.

## Done when (automated)

- [ ] A new untracked file is held as the task's stray only when one of the task's session logs since its snapshot (`_new_snap`; the worker, resume and repair logs) names its path: a Write or Edit tool call (Claude `Write`, `Edit`; Grok `write`, `search_replace`) or a shell argument. `bash docs/tests/test-work-landing.sh`
- [ ] A new file no log names gets no repair round and no hold: the New files step passes with one note line naming it (`new file not from this session: <path>`), so the person sees it. `bash docs/tests/test-work-landing.sh`
- [ ] A fixture where another process creates a file during the session lands the task with that note; a fixture where the session writes an unnamed file still gets the repair round and the hold; a hold's reason never tells a worker to move a file no log names. `bash docs/tests/test-work-landing.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: read the session logs, because they are the one record of what this session touched; snapshot timing alone cannot tell this session's files from a neighbor's.
- Decided: an unnamed new file is reported, not dropped, because files written by scripts, by `cp -r` or by tests never appear in a log, and those are the strays this check exists for (a room-booking experiment once leaked through a release).
- Source: plan 76's run, 2026-12-15: #968 held with reason=new-files for two files the person's session wrote; breaker review of plan 77.

## References

src/docs/sprintbias/scripts/work-lib.sh (`_new_strays`, `_new_step`, `_new_nudge`, `_TEST_RUNS_PY`)
src/docs/sprintbias/scripts/work.sh (`_hold_strays`)

## Grounding

**Touching:** src/docs/sprintbias/scripts/work-lib.sh, docs/tests/test-work-landing.sh, CHANGELOG.md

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

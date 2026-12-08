# Task 810: Fix tasks an agent files by hand carry Found by: agent

**Feature**: none
**Created**: 2026-12-07
**Plan**: none
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote-break.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

The field trial counts a fix task with no `**Found by**` line as escaped, a defect a person found. Every scripted filer now writes the field, but an agent that files a fix task by hand through `./sprint.sh newtask` with a `**Fixes**:` line writes none, so a defect the agent caught counts against it.

## Done when (automated)

- [ ] `./sprint.sh newtask` run from inside an AI session (emit mode or an agent env) and given a `--fixes N` link writes `**Found by**: agent`; from a plain terminal it writes `**Found by**: person`: `bash docs/tests/test-promote-break.sh`
- [ ] The build guide names `newtask … --fixes N` as the way an agent files a fix task: `bash docs/tests/test-promote-break.sh`

## Signoff (human)

## Notes

- Decided: detect the filer the way `sprintbias_ai_mode` already does (agent env → agent), because it needs no new flag for the person and no discipline from the agent.
- A new `--fixes` flag on `newtask` is a command surface change: update `help/_registry`, `help/newtask.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md`, and log it in CHANGELOG.md.

## References

docs/sprintbias/scripts/create-task.sh
docs/guides/field-trial.md
docs/tasks/review/802-field-trial-counts-tell-agent-caught-defects-from.md

## Grounding

**Touching:** docs/sprintbias/scripts/create-task.sh, docs/sprintbias/guides/build.md, docs/guides/field-trial.md, docs/tests/test-promote-break.sh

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

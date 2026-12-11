# Task 877: profile check reads a glob path in the project map (docs/x/*-lib.sh) as missing; match it as a glob

**Feature**: none
**Created**: 2026-12-11
**Plan**: none
**From plan**: 65
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`sprintbias_profile_check` in docs/sprintbias/lib.sh tests each backticked map path with
`[ -e ]`, so a glob such as `docs/sprintbias/scripts/*-lib.sh` in ## Code reads as
"no longer exist" and `./sprint.sh profile check` exits 1 although files match.
Task 870 reworded this repo's map around it.

## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names the test or
     command proving it in backticks (`bash docs/tests/test-login.sh`). An
     example stands for its class (other formats, re-runs, empty input). -->

- [ ]
- [ ]
- [ ]

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

- [ ]

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

<!-- sb:hint  Related docs or files, one path per line. -->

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

# Task 942: test-no-stale-refs.sh lines 315-317 grep the deleted promote.md, promote.sh and edges.sh, so every run prints 'No such file or directory' noise

**Feature**: none
**Created**: 2026-12-13
**Plan**: none
**From plan**: 72
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`docs/tests/test-no-stale-refs.sh` lines 315-317 list `docs/sprintbias/help/promote.md`, `scripts/promote.sh` and `scripts/edges.sh`, which no longer exist, so each run prints three `grep: … No such file or directory` lines and that check scans files that are gone (promote became ship; its pages are ship.md, ship.sh, signoff-lib.sh). Found by #928.

## Done when (automated)

- [ ] `bash docs/tests/test-no-stale-refs.sh` prints no `No such file or directory` line, and the check at line 315 scans the live ship files in place of promote and edges. `bash docs/tests/test-no-stale-refs.sh`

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

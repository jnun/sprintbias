# Task 952: Bring `docs/guides/running-tests.md` in step with finished work

**Feature**: none
**Created**: 2026-12-14
**Plan**: none
**From plan**: none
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

Work in review changed what project documents describe, or found gaps in
them (a missing term, a moved source). Each item under ## Follow-ups names
the document, what must change, and the task it came from.

## Done when (automated)

- [x] Every item under ## Follow-ups is resolved: the named document states
      the current facts, or the item is struck with a one-line reason.
- [ ] Project-map items are settled: `./sprint.sh profile check` is clean.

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

<!-- sb:doc-followups -->
## Follow-ups

- [x] `docs/guides/running-tests.md` — ## Unit Script Contract, the Waits row: name the helper ("Wait through `wait_for CAP CMD…` from docs/tests/lib-work-stub.sh: an event with a cap, never a fixed sleep"), because the suite now has one event wait and the contract should point new scripts at it. (from #937)

## Completed

**Summary**: The Waits row of running-tests.md's Unit Script Contract now names `wait_for CAP CMD…` from `docs/tests/lib-work-stub.sh` as the one event wait.

### Files changed
docs/guides/running-tests.md

### Decided
- Decided: one row edited in place, keeping the table's tab layout, because the follow-up names that row only.

### Assumptions
- `./sprint.sh profile check` reports the project map out of date because files it tracks changed since 2026-12-11; that predates this edit, which touches no file the map tracks, so the second Done when item stays open for the next `./sprint.sh profile`.


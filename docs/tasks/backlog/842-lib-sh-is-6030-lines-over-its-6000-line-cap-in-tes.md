# Task 842: lib.sh is 6030 lines, over its 6000-line cap in test-policy.sh

**Feature**: none
**Created**: 2026-12-10
**Plan**: 61
**From plan**: 61
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh; bash docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

Uncommitted work landed in review/ grew `docs/sprintbias/lib.sh` from 5978 lines (HEAD) to 6030, past the 6000-line cap `docs/tests/test-policy.sh` enforces, so test-policy.sh fails one check and every task naming it in **Tests** fails proof. The cap says delete or move code out, not raise it.

## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names the test or
     command proving it in backticks (`bash docs/tests/test-login.sh`). An
     example stands for its class (other formats, re-runs, empty input). -->

- [ ] `docs/sprintbias/lib.sh` is at or under 6000 lines by deleting or moving code out (a helper used by one script moves into that script): `bash docs/tests/test-policy.sh` passes.
- [ ] Callers of each moved helper still pass: `bash docs/tests/test-commands.sh` and each moved helper's own test pass.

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

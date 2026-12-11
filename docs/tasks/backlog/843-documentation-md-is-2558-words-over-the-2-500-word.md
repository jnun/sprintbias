# Task 843: DOCUMENTATION.md is 2558 words, over the 2,500-word cap in test-manual-lean.sh

**Feature**: none
**Created**: 2026-12-10
**Plan**: 61
**From plan**: 61
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-manual-lean.sh` fails: `DOCUMENTATION.md` is 2,558 words, over its 2,500-word cap. The growth came from uncommitted manual edits in the working tree before task 838 (838's own manual line is word-neutral), so the plan's full suite fails at close.

## Done when (automated)

- [ ] `DOCUMENTATION.md` is at most 2,500 words with every fact it carries still stated once; `bash docs/tests/test-manual-lean.sh` and `bash docs/tests/test-policy.sh` pass.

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

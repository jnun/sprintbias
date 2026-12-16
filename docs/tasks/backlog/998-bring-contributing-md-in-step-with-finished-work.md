# Task 998: Bring `CONTRIBUTING.md` in step with finished work

**Feature**: none
**Created**: 2026-12-15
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

- [ ] Every item under ## Follow-ups is resolved: the named document states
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

- [ ] `CONTRIBUTING.md` — ## How a change reaches users, ## Making a change step 5 and the repo map still describe `docs/` → `src/` mirroring and "the suite gate, before the mirror"; they need the install direction, `docs/sprintbias.installed` in the repo map (does not ship), and the hand-edit stop (#992). (from #990)
- [ ] `CONTRIBUTING.md` — ## Making a change step 2 and the suite gate text still say the tests run against `docs/`; they should say the suite tests `src/` through `docs/tests/lib-src.sh` (#992). (from #991)
- [ ] `CONTRIBUTING.md` — step 5 says `./setup.sh <project>` tries the new version anywhere; true after a release. Name `./setup.sh --unreleased <project>` for a trial of unreleased src/ (for #992's CONTRIBUTING pass). (from #993)

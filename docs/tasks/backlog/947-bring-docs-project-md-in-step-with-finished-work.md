# Task 947: Bring `docs/project.md` in step with finished work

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

- [ ] `docs/project.md` — ## Known edges says test-work-landing.sh "runs near its 100 s bound"; it ran 71 s in the full run after the split, so the edge is stale; refresh with `./sprint.sh profile`. (from #878)
- [ ] `docs/project.md` — ## Known edges says `test-work-landing.sh` runs near its 100 s bound; alone it now runs in about 17 s, and #883 owns the under-60 s outcome. Refresh with ./sprint.sh profile. (from #882)
- [ ] `docs/project.md` — ## Known edges says test-work-landing.sh runs near its 100 s bound; it ran in about 17 s alone (#882) and green in both full runs here. Task #880 brings project.md in step. (from #883)
- [ ] `docs/project.md` ## Known edges ("Timing and load") — says `run-all.sh` prints a `slow:` line "for any script over its 60 s budget" in elapsed terms; it should read "over its 60 CPU-second budget" and point at the totals line's load note as the quiet-run test. Refresh with `./sprint.sh profile`. (from #931)
- [ ] `docs/project.md` — **Build:** says `./release.sh` fills `src/`, and **Deploy:** says it mirrors `docs/` → `src/` and commits, tags and pushes; it now installs `src/` here and runs no git; refresh with `./sprint.sh profile` (#947). (from #990)
- [ ] `docs/project.md` — **Tests:** and **Code** describe `docs/sprintbias/` as the live framework under test; refresh with `./sprint.sh profile` once #992 moves the dev docs (#992). (from #991)
- [ ] `docs/project.md` — **Deploy** still says `release.sh` mirrors `docs/` → `src/` and commits, tags and pushes; **Language**, **Patterns** and **Error handling** name `docs/sprintbias/` paths (#947). (from #992)

# Task 993: setup.sh into another project installs only released code

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: 990
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-release.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

SprintBias builds itself, and today the copy it runs is the copy it edits: `./sprint.sh` runs `docs/sprintbias/`, the workers edit `docs/sprintbias/`, and `release.sh` mirrors `docs/` into `src/`. A run reloads those files from disk all along (each look-again round's `work.sh`, every proof's `proof.sh` and `lib.sh`, plan start, the breaker, the CLI wrappers), so in plan 76 the run that built #968 proved #964 and #976 with the `lib.sh` and `work.sh` #968 was editing. The person's decision (2026-12-15): this repo runs SprintBias exactly as an installed project does, `docs/` and `docs/sprintbias/` being the installed copy; all editing happens in `src/`; `./release.sh`, run when the work is done, is the one thing that changes the installed copy.

Under the new model `src/` holds work in progress between releases, so `./setup.sh ../mindoverlabs` would install unreleased code into a client project.

## Done when (automated)

- [ ] `release.sh` records each release's file manifest (path and hash of every installed file) in `src/`; `./setup.sh <project>` compares `src/` with it and, when `src/` has changes since the last release, says so in one line naming the release command, and installs only on a `--unreleased` flag. `bash docs/tests/test-release.sh`
- [ ] An install from a clean `src/` (no changes since its release) runs as today with no extra line. `bash docs/tests/test-release.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: refuse with a named flag rather than warn and install, because installing half-built code into a client project is the failure this guards; the flag keeps a deliberate trial possible.
- `install.sh` (the curl bootstrap) installs from a GitHub tag and is unaffected.
- Source: the person's decision, 2026-12-15.

## References

release.sh (its manifest), setup.sh (its start)

## Grounding

**Touching:** release.sh, setup.sh, docs/tests/test-release.sh, CHANGELOG.md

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

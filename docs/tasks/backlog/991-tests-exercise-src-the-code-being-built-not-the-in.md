# Task 991: Tests exercise src/, the code being built, not the installed copy in docs/

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: 990
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-tests-use-src.sh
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

The tests copy or run `docs/sprintbias/` (123 of 145 scripts, 1,458 references, among them every work board `lib-work-stub.sh` builds with `cp -R "$ROOT/docs/sprintbias/."`, and 32 scripts that run the repo's own `./sprint.sh`). Under the new model that is the installed copy, so a test would check the old code, not the change.

## Done when (automated)

- [ ] The shared test setup defines one framework path, `src/docs/sprintbias/` (with `src/sprint.sh` and the `src/` templates), and every test that builds a board or a sandbox copies or installs from it; no test copies, sources or runs `$ROOT/docs/sprintbias/` or the repo's root `sprint.sh`, except a test of the installed copy itself. `bash docs/tests/test-tests-use-src.sh`
- [ ] A guard script `docs/tests/test-tests-use-src.sh` fails on any test line that loads the installed copy outside that exception, and proves it on a probe file. `bash docs/tests/test-tests-use-src.sh`
- [ ] The full suite passes against `src/`, recorded under ## Completed with its time. `bash docs/tests/test-tests-use-src.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: one framework path in the shared setup, because 1,458 scattered paths drift and one name is easy to guard.
- Decided: change by shell where the edit is mechanical (a path prefix), and by hand only where a test reads the repo's own board.
- Source: the person's decision, 2026-12-15.

## References

docs/tests/lib-work-stub.sh (`ROOT`, the board copy), docs/tests/lib-checks.sh (`REPO`)
docs/tests/lib-release-src.sh (`sb_release_src`: builds the next release from `docs/`; it builds from `src/` now)
docs/tests/run-all.sh
docs/guides/running-tests.md

## Grounding

**Touching:** docs/tests/*.sh (the framework path in every script), docs/tests/test-tests-use-src.sh (new), docs/guides/running-tests.md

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

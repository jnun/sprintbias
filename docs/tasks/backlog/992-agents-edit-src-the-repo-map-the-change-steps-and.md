# Task 992: Agents edit src/: the repo map, the change steps and open tasks name src/ paths

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: 990, 991
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-validate-tasks.sh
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

Every development rule and every open task still says to edit `docs/sprintbias/`: CLAUDE.md, CONTRIBUTING.md (the repo map and ## Making a change step 1, "Edit the live file: under docs/"), `docs/guides/`, and the **Touching:**, **Uses:** and References paths of open tasks such as plan 77's.

## Done when (automated)

- [ ] CLAUDE.md and CONTRIBUTING.md say it once each: edit `src/`; `./release.sh` installs it into `docs/`; `docs/sprintbias/`, the root `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` and the templates are the installed copy, changed only by a release. The repo map's Ships column reads the same way. `bash docs/tests/test-no-stale-refs.sh`
- [ ] Every open task (backlog/, next/, doing/) has its **Touching:**, **Uses:** and References paths under the shipped tree rewritten from `docs/sprintbias/…` (and the root shipped files) to `src/…`, by one shell pass whose list goes under ## Completed; done/ and history stay as written. `bash docs/tests/test-validate-tasks.sh`
- [ ] `docs/guides/` (running-tests, command-matrix, provider-reality) name `src/` as the place to edit and test. `bash docs/tests/test-no-stale-refs.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: rewrite open tasks by shell, because the change is a path prefix and every open task needs it before its worker reads it.
- Source: the person's decision, 2026-12-15.

## References

CLAUDE.md, CONTRIBUTING.md (repo map, ## Making a change)
docs/guides/running-tests.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md
docs/tests/test-no-stale-refs.sh

## Grounding

**Touching:** CLAUDE.md, CONTRIBUTING.md, docs/guides/running-tests.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md, docs/tests/test-no-stale-refs.sh, open task files under docs/tasks/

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

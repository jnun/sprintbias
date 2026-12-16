# Task 990: release.sh installs src/ into this repo the way setup.sh installs any project

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: none
**Dependents**: 991, 992, 993
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-release.sh, bash docs/tests/test-setup-guard.sh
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

This task turns `release.sh` around: from mirroring `docs/` into `src/` to installing `src/` into this repo.

## Done when (automated)

- [ ] `./release.sh` takes `src/` as the source: its suite gate runs the tests against `src/` (after #991), it bumps `src/VERSION` and rolls `CHANGELOG.md`, then installs `src/` into this repo the way `setup.sh` installs a project: `docs/sprintbias/`, the root `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` and the `.TEMPLATE-*` files are replaced from `src/`, and a byte check proves the installed copy equals `src/`. `bash docs/tests/test-release.sh`
- [ ] The install leaves this repo's own work and dev files exactly as they are: `docs/tasks/`, `docs/plans/`, `docs/bugs/`, `docs/ideas/`, `docs/history/`, `docs/tests/`, `docs/guides/`, `docs/sprintbias.conf`, `.local.conf`, `.state` (its counters keep rising as `setup.sh` keeps them), and the dev `CLAUDE.md`, `AGENTS.md`, `README.md`, `CONTRIBUTING.md`, which get no pointer block. `bash docs/tests/test-release.sh`
- [ ] `setup.sh` still refuses to install into the SprintBias source repo when run by hand (`is_sprintbias_source`); only `release.sh` installs here, through one named path. `bash docs/tests/test-setup-guard.sh`
- [ ] `./release.sh --dry-run` lists what the install would replace and runs nothing; `./release.sh --no-bump` installs with no version change, for updating the running copy between versions; the install gate (a temp project, `./sprint.sh status` and `--version`) still runs. `bash docs/tests/test-release.sh`
- [ ] The switch happens once: the release that ships this task first mirrors `docs/` into `src/` the old way (so `src/` holds every unreleased change from plans 75 and 76), then installs from `src/` from then on; ## Completed records the version at the switch. `bash docs/tests/test-release.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: the person chose this model on 2026-12-15: edit `src/`, install with `release.sh`, so the SprintBias that runs a build is never the one being changed.
- Decided: `release.sh` reuses `setup.sh`'s install logic through one named entry rather than a second copier, so this repo installs exactly as a project does.
- #991 points the tests at `src/`, #992 moves the docs and open tasks to `src/` paths, #993 keeps other projects on released code. This plan runs before plan 77, so plan 77 builds in `src/`.
- Source: plan 76's run, 2026-12-15; the person's decision the same day.

## References

release.sh (its mirror, gates and manifest: ROOT_FILES, TEMPLATE_FILES, the suite and install gates)
setup.sh (`is_sprintbias_source`, the install steps, `pointer_block`, `sb_state_write`)
docs/tests/test-setup-guard.sh, docs/tests/test-release-tag.sh (existing release and guard tests)
CONTRIBUTING.md (## How a change reaches users)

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

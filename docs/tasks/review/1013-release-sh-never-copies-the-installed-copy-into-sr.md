# Task 1013: release.sh never copies the installed copy into src/; a missing record stops the release when the copies differ

**Feature**: none
**Created**: 2026-12-16
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-release.sh, bash docs/tests/test-release-tag.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

The first `./release.sh` after plan 78 found no `docs/sprintbias.installed` and ran the one-time switch: it copied the installed copy over `src/`, reverting three fixes that lived only in `src/` (`signoff-lib.sh`, `work-lib.sh`, `work.sh`: #996 and #1004). The switch assumed edits were made in the installed copy, which stopped being true once #991 moved editing to `src/`. The release was stopped in its suite gate and `src/` restored from the switch backup.

## Done when (automated)

- [x] `release.sh` writes nothing into `src/` but `src/VERSION` and `src/.release-manifest`: the switch mirror and its backup are gone (`bash docs/tests/test-release.sh`).
- [x] With no record, a release whose installed copy differs from `src/` stops before any change and names each differing file; both copies stay as they were (`bash docs/tests/test-release.sh`).
- [x] With no record and matching copies, a release gates, bumps, installs and writes the record (`bash docs/tests/test-release.sh`).
- [x] The publish and gate cases still pass with new files planted in `src/` (`bash docs/tests/test-release-tag.sh`).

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

## Completed

**Summary**: `release.sh` no longer has a step that copies into `src/`; a missing install record now stops the release when the installed copy and `src/` differ, naming each file.

### Files changed
release.sh
docs/tests/test-release.sh
docs/tests/test-release-tag.sh

### Decided
- Decided: delete the switch, not repair it, because with no record nothing tells which copy is newer, and the record now exists and is tracked in git.
- Decided: a missing record with matching copies proceeds, because nothing can be lost; with differing copies it stops, because either direction could lose an edit.
- Decided: no CHANGELOG bullet, because release.sh does not ship.

### Assumptions
- This repo's record was rebuilt by hand on 2026-12-16 from the installed copy, which is what 0.0.176 installed.

**Proof**: 2026-12-16 · bash docs/tests/test-release.sh; bash docs/tests/test-release-tag.sh · pass

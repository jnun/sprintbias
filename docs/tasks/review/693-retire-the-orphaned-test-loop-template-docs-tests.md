# Task 693: Retire the orphaned test-loop template docs/tests/.TEMPLATE-test.md now that newtest is gone

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: 524
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

## Problem

`newtest` is retired, and its template `docs/tests/.TEMPLATE-test.md` is already deleted. `setup.sh` already removes it from older installs. The maintainer test guide still describes it and still lists test loops a user writes with `newtest`. That text points readers at a command and a file that no longer exist.

## Done when (automated)

- [x] `docs/guides/running-tests.md` names neither `newtest` nor `.TEMPLATE-test.md`, and its table lists only the suite and smoke scripts. A new check in `docs/tests/test-no-stale-refs.sh` fails on either name there: `bash docs/tests/test-no-stale-refs.sh`
- [x] `docs/tests/user-testing.md` lists `newidea`, `newfeature`, `newbug` under Creating work, without `newtest`. The same new check covers it: `bash docs/tests/test-no-stale-refs.sh`
- [x] No live file names `.TEMPLATE-test.md` except `setup.sh`'s retired list, `CHANGELOG.md`, and the two tests that prove its removal (`docs/tests/test-setup-guard.sh`, `docs/tests/test-files-only.sh`). The new check enforces it: `bash docs/tests/test-no-stale-refs.sh`
- [x] The removal still works: `bash docs/tests/test-setup-guard.sh` and `bash docs/tests/test-files-only.sh` pass.

## Signoff (human)

None — removing stale text needs no person's check.

## Notes

- Decided: the guide is our own maintainer doc, so the worker rewrites it directly, because the change only removes stale text.
- Decided: add a new check to `test-no-stale-refs.sh`, because its current pattern (`./sprint.sh newtest`) passes today while the guide still says "with newtest".
- Decided: `docs/guides/command-matrix.md` keeps naming `newtest` in its retired-names table, because that table maps each retired name to its replacement.
- Decided: `setup.sh`'s legacy-rename loop entry `docs/tests/TEMPLATE-test.md` stays, because it migrates very old installs and names the undotted file.
- Decided: Depends on cleared, because 524 is in done/.

## References

- `docs/guides/running-tests.md` — the stale table row and template sentence
- `docs/tests/user-testing.md` — Creating work list
- `docs/tests/test-no-stale-refs.sh` — the guard that gains the check
- `setup.sh` — retired-files list (already removes `docs/tests/.TEMPLATE-test.md`)

## Grounding

**Touching:** docs/guides/running-tests.md, docs/tests/user-testing.md, docs/tests/test-no-stale-refs.sh
**Uses:** setup.sh, docs/tests/test-setup-guard.sh, docs/tests/test-files-only.sh
**Sources:** `docs/guides/running-tests.md` (maintainer test ladder), `CONTRIBUTING.md` (what ships: docs/tests/ ships as an empty folder)
**Standards:** `docs/sprintbias/guides/doc-style.md` → the guide rewrite
**Terms:**
- None.
**Conflicts:**
- The guide says `.TEMPLATE-test.md` ships and users write test loops in `docs/tests/`; `CONTRIBUTING.md` says `docs/tests/` ships as a folder only and the template is retired → the guide follows CONTRIBUTING.md.

## Questions

**Status: READY**

### Already complete
- `docs/tests/.TEMPLATE-test.md` is deleted; `setup.sh` lists it as retired and `test-setup-guard.sh` / `test-files-only.sh` prove an update removes it.
- `sprint.sh` prints the replacement when `newtest` is typed; `test-no-stale-refs.sh` (34/34 pass) bans `./sprint.sh newtest` invocations.

### Remaining work
- Drop the `docs/tests/*.md … newtest` row and the `.TEMPLATE-test.md` sentence from `docs/guides/running-tests.md`.
- Drop `newtest` from `docs/tests/user-testing.md` Creating work.
- Add the check to `docs/tests/test-no-stale-refs.sh` with the allowlist above.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The maintainer test guide and the user checklist no longer name `newtest` or `.TEMPLATE-test.md`, and a new check in `test-no-stale-refs.sh` keeps both names out.

Tests run: `bash docs/tests/test-no-stale-refs.sh` (35/35), `bash docs/tests/test-setup-guard.sh` (74/74), `bash docs/tests/test-files-only.sh` (72/72), `bash docs/tests/test-commands.sh` (all surfaced). Negative checks: a `newtest` line added to `user-testing.md` and a probe file naming `.TEMPLATE-test.md` under `docs/guides/` each made the new check fail; both were removed.

### Decided
- Decided: the guide's closing sentence now says `docs/tests/` ships to a user's project as an empty folder, because that is what CONTRIBUTING.md's repo map says and it replaces the stale template sentence.
- Decided: the new check is one grep pair (two named files for either name, every policed file plus `setup.sh` for the template name with the allowlist), because one PASS/FAIL line covers all three Done when items.
- Decided: no CHANGELOG bullet, because the change touches only maintainer docs and a test.

### Edges found
- Pre-existing: `test-no-stale-refs.sh`'s "not started" check greps `help/promote.md`, `scripts/promote.sh` and `scripts/edges.sh`, which no longer exist, so it prints three `No such file` lines on stderr. The check still passes; left as is, outside this task.

### Files changed
- docs/guides/running-tests.md
- docs/tests/user-testing.md
- docs/tests/test-no-stale-refs.sh

**Proof**: 2026-12-02 · bash docs/tests/test-no-stale-refs.sh · pass

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed

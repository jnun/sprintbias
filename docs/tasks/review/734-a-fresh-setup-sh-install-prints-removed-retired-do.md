# Task 734: A fresh setup.sh install prints 'Removed retired docs/sprintbias/ai/.gitkeep'

**Feature**: none
**Created**: 2026-11-29
**Plan**: 61
**From plan**: 48
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-setup-guard.sh, bash docs/tests/test-upgrade-layout.sh
**Refined**: 0
**Reworked**: 0

## Problem

A first `setup.sh` run into an empty folder prints `Removed retired docs/sprintbias/ai/.gitkeep` and `Pruned 1 retired framework file(s)`. setup.sh's directory step calls `safe_mkdir` on `docs/sprintbias/scripts` and `docs/sprintbias/ai`, then touches `.gitkeep` into every empty folder (`find docs -type d -empty`) before the src/ walk fills them, and its `RETIRED_FRAMEWORK_FILES` list (`docs/sprintbias/ai/.gitkeep`) removes the ai/ one. Nothing breaks, but a new user's first install reports pruning a file it just made. Seen 2026-11-29 while testing #733.

## Done when (automated)

- [x] A fresh `setup.sh` install into an empty folder prints no `Removed retired` or `Pruned` line. Proven in `bash docs/tests/test-setup-guard.sh`.
- [x] A fresh install leaves no `.gitkeep` anywhere under `docs/sprintbias/`. Proven in `bash docs/tests/test-setup-guard.sh`.
- [x] An upgrade from a project that still has `docs/sprintbias/ai/.gitkeep` or `docs/sprintbias/scripts/.gitkeep` removes both. Proven in `bash docs/tests/test-setup-guard.sh`.
- [x] `docs/tests/test-upgrade-layout.sh` compares `docs/sprintbias/` with `src/docs/sprintbias/` by plain `diff -r` (no `-x .gitkeep`) and passes: `bash docs/tests/test-upgrade-layout.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Same cause, second symptom (seen 2026-12-01 in `docs/tests/test-upgrade-layout.sh`): an install leaves `docs/sprintbias/scripts/.gitkeep` beside the scripts, so `docs/sprintbias/` differs from `src/docs/sprintbias/`. That test compares with `diff -r -x .gitkeep` until this lands; drop the `-x .gitkeep` then.
- Decided: delete the two `safe_mkdir "docs/sprintbias/scripts"` and `safe_mkdir "docs/sprintbias/ai"` lines in setup.sh's directory step, because the src/ walk already makes each folder (`safe_mkdir "$(dirname "$rel_path")"`) as it copies files into it; deleting the step beats filtering `.gitkeep` afterwards.
- Decided: add `docs/sprintbias/scripts/.gitkeep` to `RETIRED_FRAMEWORK_FILES` beside the ai/ entry, because older installs carry it and `docs/sprintbias/` should match `src/docs/sprintbias/` exactly. An upgrade still prints `Removed retired …` for those; that line is accurate there.

## References

setup.sh
docs/tests/test-setup-guard.sh
docs/tests/test-upgrade-layout.sh

## Grounding

**Touching:** setup.sh, docs/tests/test-setup-guard.sh, docs/tests/test-upgrade-layout.sh, CHANGELOG.md
**Uses:** src/docs/sprintbias/, src/VERSION
**Sources:** `setup.sh` (installer: directory step, src/ walk, retired-files list), `docs/tests/test-setup-guard.sh` (setup.sh install/upgrade checks), `docs/tests/test-upgrade-layout.sh` (framework-folder layout after install and upgrade)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- `test-upgrade-layout.sh` excludes `.gitkeep` from its framework diff to paper over this bug → the work removes the exclusion once installs stop writing them.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `setup.sh` directory step still calls `safe_mkdir` on `docs/sprintbias/scripts` and `docs/sprintbias/ai` before the `find docs -type d -empty -exec touch {}/.gitkeep` line.
- `RETIRED_FRAMEWORK_FILES` lists `docs/sprintbias/ai/.gitkeep` only; nothing removes `docs/sprintbias/scripts/.gitkeep`.
- `test-upgrade-layout.sh` still diffs with `-x .gitkeep` (two checks); `test-setup-guard.sh` has no fresh-install output check for `Removed retired`/`Pruned`.

### Remaining work
- Delete the two `docs/sprintbias/scripts` and `docs/sprintbias/ai` `safe_mkdir` lines in setup.sh.
- Add `docs/sprintbias/scripts/.gitkeep` to `RETIRED_FRAMEWORK_FILES`.
- `test-setup-guard.sh`: a fresh install prints no `Removed retired`/`Pruned` line and leaves no `.gitkeep` under `docs/sprintbias/`; an upgrade with both stray `.gitkeep` files removes them.
- `test-upgrade-layout.sh`: drop `-x .gitkeep` from both diffs.
- One `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: setup.sh no longer makes empty `docs/sprintbias/scripts` and `docs/sprintbias/ai` folders before the src/ walk, so a fresh install writes and prunes no `.gitkeep` there, and an upgrade removes the old `ai/` and `scripts/` ones.

Tests run: `bash docs/tests/test-setup-guard.sh` (129 passed), `bash docs/tests/test-upgrade-layout.sh` (42 passed), `bash docs/tests/test-commands.sh` (pass).

### Decided
- Decided: deleted the two `safe_mkdir` lines rather than filtering `.gitkeep` afterwards, because the src/ walk already makes each folder as it copies into it.
- Decided: added `docs/sprintbias/scripts/.gitkeep` to `RETIRED_FRAMEWORK_FILES`, because older installs carry it and `docs/sprintbias/` should match `src/docs/sprintbias/` exactly.

### Tests added
- test-setup-guard.sh section 9 guards that a fresh install prints no `Removed retired`/`Pruned` line, leaves no `.gitkeep` under `docs/sprintbias/`, and that an upgrade removes stray `ai/` and `scripts/` `.gitkeep` files.
- test-upgrade-layout.sh now diffs `docs/sprintbias/` against `src/docs/sprintbias/` with plain `diff -r`, guarding that installs add no stray files there.

### Edges found
- upgrade: a project from an older install still holds `docs/sprintbias/scripts/.gitkeep`; now retired.

### Files changed
- setup.sh
- docs/tests/test-setup-guard.sh
- docs/tests/test-upgrade-layout.sh
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-setup-guard.sh && bash docs/tests/test-upgrade-layout.sh · pass

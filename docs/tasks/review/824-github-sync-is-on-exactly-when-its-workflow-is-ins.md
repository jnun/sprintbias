# Task 824: GitHub sync is on exactly when its workflow is installed

**Feature**: none
**Created**: 2026-12-07
**Plan**: 58
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-sync.sh, docs/tests/test-setup-guard.sh
**Refined**: 0
**Reworked**: 0

## Problem

Two sources say whether GitHub sync is on, and they can disagree. Setup writes `PLATFORM` in `docs/.platform-config`; the installed workflow file is what actually runs. When a project keeps its own `.github/workflows/sync-tasks-to-issues.yml`, setup warns but still records `PLATFORM="github-issues"`, so `./sprint.sh sync` pushes and promises "GitHub Actions will update issues" while nothing syncs. The `PLATFORM` parsing is also written twice (`setup.sh` and `sync.sh`).

## Done when (automated)

- [x] Sync counts as on exactly when `.github/workflows/sync-tasks-to-issues.yml` exists and is SprintBias's own (the same check setup uses, `github_file_ours`): `bash docs/tests/test-sync.sh`
- [x] `./sprint.sh sync` with a project's own workflow under that name stops with one line naming the file and the rename, and changes nothing: `bash docs/tests/test-sync.sh`
- [x] Setup decides keep/enable/remove from the installed workflow, writes no `docs/.platform-config`, and removes an old one on update: `bash docs/tests/test-setup-guard.sh`
- [x] An install that still has `docs/.platform-config` with `PLATFORM="none"` and no workflow stays off after the update: `bash docs/tests/test-setup-guard.sh`
- [x] An install whose old `docs/.platform-config` says `PLATFORM="github-issues"` with SprintBias's workflow in place stays on after the update, and one whose workflow is gone reads as off: `bash docs/tests/test-setup-guard.sh`
- [x] Setup's closing line and `docs/guides/github-projects-setup.md` name committing and pushing `.github/` only, and the guide turns sync off through setup's **Keep GitHub Issues sync?** (no) or by deleting the workflow file: `bash docs/tests/test-setup-guard.sh`
- [x] No shipped file or test names `docs/.platform-config` or a `PLATFORM=` key apart from setup's one-time removal of the old file: `grep -rn "platform-config" setup.sh docs/sprintbias DOCUMENTATION.md docs/guides docs/tests`

## Signoff (human)


## Notes

- Decided: the installed workflow file is the one source of truth, because it is what GitHub runs; a separate flag can only drift from it.
- Update `docs/guides/github-projects-setup.md` where it names `docs/.platform-config`; log the change in CHANGELOG.md.
- Decided: `help/sync.md` and `docs/guides/github-label-project-sync.md` stay as they are, because neither names `docs/.platform-config`.
- Decided: `sync.sh` uses the same one-line ownership grep as setup's `github_file_ours`, and `test-sync.sh` asserts the two patterns are identical, because `setup.sh` runs from the package before `lib.sh` is installed and the test holds the pair together.
- Decided: an update with an old `docs/.platform-config` ignores its value and reads only the workflow file, because a `PLATFORM="none"` install already had setup remove the workflow, and a `github-issues` install whose workflow is gone was not syncing anyway.
- Decided: a project's own `sync-tasks-to-issues.yml` reads as off in setup (the Enable prompt shows, and its keep-warning stays), because sync cannot run until that file is SprintBias's.
- Decided: `sync.sh` runs the workflow check inside its existing preflight, before anything is staged, because the preflight is what keeps a run all-or-nothing.
- Decided: `## Signoff (human)` stays empty, because temp-project tests prove every outcome.
- Consequence: `docs/.platform-config` and its `PLATFORM` key stop existing; sync is on when SprintBias's `sync-tasks-to-issues.yml` is installed and off when it is not, was `PLATFORM="github-issues"` / `PLATFORM="none"`, because the workflow file is what GitHub runs.

## References

setup.sh
docs/sprintbias/scripts/sync.sh
docs/guides/github-projects-setup.md

## Grounding

**Touching:** setup.sh, docs/sprintbias/scripts/sync.sh, docs/guides/github-projects-setup.md, docs/tests/test-sync.sh, docs/tests/test-setup-guard.sh, CHANGELOG.md
**Uses:** src/.github/workflows/sync-tasks-to-issues.yml, docs/sprintbias/lib.sh
**Sources:** `CONTRIBUTING.md` (repo map: `setup.sh` and the `src/.github/` workflows ship; `sync.sh` ships via release), `DOCUMENTATION.md` (manual; names no `docs/.platform-config`, stays as is), `docs/guides/running-tests.md` (unit-script contract for the two tests), `docs/project.md` ## Environments (CI = the sync workflows)
**Standards:** `docs/guides/github-projects-setup.md` → turn-on/turn-off steps (rewritten to the workflow file); `CLAUDE.md` → ## Guiding principles (one source per rule: the workflow file is the only switch)
**Terms:**
- None.
**Conflicts:**
- `docs/guides/github-projects-setup.md` and setup's closing line name `docs/.platform-config` as the switch and a file to commit → this task rewrites both to the workflow file (Done when lines 5 and 6).
- `CHANGELOG.md` Unreleased bullets describe `PLATFORM=` quote handling from earlier work → add one new bullet for this change; leave the released wording to the roll-up.
- #825 also touches `setup.sh`, `sync.sh`, both tests and the guide → the two run in sequence by Touching; neither needs the other's result, so no Depends on.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `setup.sh` `github_file_ours` exists and `install_github_files` already warns on a project's own workflow, but setup still reads `CURRENT_PLATFORM` from `docs/.platform-config`, calls `write_platform_config` on enable/disable, and its closing line names `docs/.platform-config`.
- `docs/sprintbias/scripts/sync.sh` decides on/off from `PLATFORM=` in `docs/.platform-config`; it never looks at the workflow file, so a project's own workflow passes and prints "GitHub Actions will update issues shortly."
- `docs/tests/test-sync.sh` (Test 14) and `docs/tests/test-setup-guard.sh` (task 813 block, quote-handling block, guide text check) assert the `PLATFORM` file.

### Remaining work
- `setup.sh`: derive sync on/off from `.github/workflows/sync-tasks-to-issues.yml` via `github_file_ours` (present and ours = on); delete `write_platform_config` and the `CURRENT_PLATFORM` read; remove an old `docs/.platform-config` on update; closing line names `.github/` only.
- `sync.sh`: replace the `PLATFORM` read with the same file test and grep pattern; a project's own workflow stops with one line naming the file and asking to rename it, before anything is staged.
- Tests: rewrite Test 14 in `test-sync.sh` (absent / ours / own workflow, pattern-identity check against setup); rewrite the `PLATFORM` checks in `test-setup-guard.sh` to workflow presence, add the old-config migration cases.
- Update `docs/guides/github-projects-setup.md` and add one `### Changed` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: GitHub sync is on exactly when SprintBias's own `sync-tasks-to-issues.yml` is installed; setup and `sync.sh` read that file, `docs/.platform-config` is gone, and `sync` stops on a project's own workflow of that name.

Tests run: `bash docs/tests/test-sync.sh` (79 passed), `bash docs/tests/test-setup-guard.sh` (122 passed), `bash docs/tests/test-commands.sh` (all surfaced), the Done-when grep.

### Decided
- Consequence: `docs/.platform-config` and its `PLATFORM` key stop existing; sync is on when SprintBias's `sync-tasks-to-issues.yml` is installed and off when it is not, was `PLATFORM="github-issues"` / `PLATFORM="none"`, because the workflow file is what GitHub runs.
- Decided: setup's internal `PLATFORM` variable becomes the boolean `GH_SYNC_ON` set by a new `github_sync_on` helper (present and `github_file_ours`), and the fresh-install summary prints `GitHub sync: on|off` instead of `Platform: …`, because a two-state switch needs no platform name.
- Decided: answering yes to **Enable GitHub Issues sync** while the project's own workflow holds the name keeps sync off and prints no "installed" line, because `install_github_files` already warns and nothing will sync.
- Decided: the old file is removed with `git rm || rm`, like setup's other retired files.
- Decided: the migration tests in `test-setup-guard.sh` write the old file through one `OLD_CFG` name, the one test mention the Done-when grep shows, because proving the one-time removal needs the old file.
- Decided: `src/docs/sprintbias/scripts/sync.sh` still reads the old flag until `./release.sh` mirrors `docs/`; that is the maintainer's step.

### Edges found
- Migration: old `PLATFORM="github-issues"` with the workflow deleted reads as off (Enable prompt shows, nothing is copied back).
- Ownership: a project's own `sync-tasks-to-issues.yml` stops `sync` before staging, with no "GitHub Actions will update" promise.

New tests guard: Test 14 in `test-sync.sh` (own workflow stops sync; ownership pattern identical to setup's `github_file_ours`); the task 813 block in `test-setup-guard.sh` (no flag file written, old flag removed and ignored in the three migration cases, closing line and guide name `.github/` only and both off switches).

### Files changed
- setup.sh
- docs/sprintbias/scripts/sync.sh
- docs/guides/github-projects-setup.md
- docs/tests/test-sync.sh
- docs/tests/test-setup-guard.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-sync.sh && bash docs/tests/test-setup-guard.sh · pass

**Breaker**: 34 cases tried · polish

**Polished**: 2026-12-08 · 5 fixed · 0 filed

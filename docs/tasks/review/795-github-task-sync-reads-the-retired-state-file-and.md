# Task 795: GitHub task sync reads the retired state file and a mistyped trigger path

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: none
**Dependents**: 796
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

A project that opts into GitHub sync gets a task sync that fails on its first run. The reusable workflow `.github/workflows/sync-tasks-reusable.yml` defaults `state_file` to `docs/sprintbias/DOC_STATE.md`, and `setup.sh` migrates that file to `docs/sprintbias.state` and deletes it, so the "Validate structure" step stops the run. The caller template `sync-tasks-to-issues.yml` still watches `docs/docs/tasks/**/*.md`, a path that never exists, and comments the stale `state_file` default. The `sync-status-to-label.yml` caller differs between `src/.github/workflows/` and the repo-root copy, and the root copy points at a `GITHUB-PROJECTS-SETUP.md` that does not exist.

## Done when (automated)

- [x] The reusable task sync reads `docs/sprintbias.state` by default, and a fresh install's sync passes its structure check: `bash docs/tests/test-github-sync.sh`
- [x] The caller workflow triggers on `docs/tasks/**/*.md` only, and its comments name `docs/sprintbias.state`: `bash docs/tests/test-github-sync.sh`
- [x] Each caller file in `src/.github/workflows/` matches its repo-root `.github/workflows/` copy byte for byte: `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- `docs/tests/test-github-sync.sh` is new: a shell check over the workflow YAML (grep/python3), no live GitHub call. #796 and #797 add their cases to it.
- Decided: keep the `state_file` input and change its default, because a caller that pins it keeps working and a removed input would fail every caller that sets it.
- Decided: the src/ caller is the source and the root copy matches it, because src/ is what installs into projects.
- `docs/guides/github-projects-setup.md` already names `docs/sprintbias.state` in its troubleshooting entry; this task brings the workflows in step with it.
- Decided: the structure-check case runs the "Validate structure" step's shell against a `./setup.sh` install in a temp folder, because the step only tests that the state file and tasks folder exist and a live GitHub run stays the person's signoff.

## References

docs/guides/github-projects-setup.md
docs/guides/github-label-project-sync.md
.github/workflows/sync-tasks-reusable.yml
src/.github/workflows/sync-tasks-to-issues.yml
setup.sh

## Grounding

**Touching:** .github/workflows/sync-tasks-reusable.yml, .github/pull_request_template.md, .github/ISSUE_TEMPLATE/, .github/workflows/sync-tasks-to-issues.yml, src/.github/workflows/sync-tasks-to-issues.yml, .github/workflows/sync-status-to-label.yml, docs/tests/test-github-sync.sh, CHANGELOG.md
**Uses:** setup.sh, src/.github/workflows/sync-status-to-label.yml, docs/tests/run-all.sh
**Sources:** `CONTRIBUTING.md` (repo map: `src/.github/` ships and is edited in `src/`), `docs/guides/running-tests.md` (unit-script contract for the new test)
**Standards:** `CONTRIBUTING.md` → ## Making a change (log the user-facing fix in `CHANGELOG.md`); `docs/guides/running-tests.md` → unit-script contract for `docs/tests/test-github-sync.sh`
**Terms:**
- None.
**Conflicts:**
- `docs/guides/github-projects-setup.md` names `docs/sprintbias.state` while the reusable workflow defaults to `docs/sprintbias/DOC_STATE.md` → the workflow follows the guide.
- The root `sync-status-to-label.yml` differs from `src/.github/workflows/sync-status-to-label.yml` → the root copy takes the src/ text, per the Decided line in Notes.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `.github/workflows/sync-tasks-reusable.yml` `state_file` input still defaults to `docs/sprintbias/DOC_STATE.md`; "Validate structure" only tests the file exists, so the new default is enough.
- Both `sync-tasks-to-issues.yml` copies (identical) still list `docs/docs/tasks/**/*.md` and comment the old `state_file` default.
- `sync-status-to-label.yml`: root copy differs from src/ (GITHUB-PROJECTS-SETUP.md pointer, extra "See:" line).
- `docs/tests/test-github-sync.sh` does not exist yet.
- `docs/guides/github-projects-setup.md` troubleshooting already names `docs/sprintbias.state`.

### Remaining work
- Change the `state_file` default and description to `docs/sprintbias.state` in the reusable workflow.
- Drop the `docs/docs/tasks/**/*.md` trigger and fix the `state_file` comment in both `sync-tasks-to-issues.yml` copies.
- Copy `src/.github/workflows/sync-status-to-label.yml` over the root copy.
- Add `docs/tests/test-github-sync.sh` covering the default, the triggers, the byte-match, and the structure check on a temp `./setup.sh` install.
- One `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The reusable task sync now defaults to `docs/sprintbias.state`, the caller watches only `docs/tasks/**/*.md`, and every repo-root `.github/` copy matches its src/ source.

Tests run: `bash docs/tests/test-github-sync.sh` (12 passed; with the old default restored it fails 4, so it guards the regression), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-no-stale-refs.sh`.

New test `docs/tests/test-github-sync.sh` guards: the reusable `state_file`/`tasks_path` defaults, no workflow naming `DOC_STATE`, the caller's exact push paths and state comment, byte-match of each src/ caller with its root copy, and the "Validate structure" step's own shell passing on a fresh `./setup.sh` install.

### Decided
- Decided: the root `.github/pull_request_template.md` and `.github/ISSUE_TEMPLATE/*` also take their src/ text, because they carried the same `DOC_STATE.md` drift and the Notes rule (src/ is the source) covers them.
- Decided: the test extracts the step's `run:` block with python3 line parsing, because PyYAML is not a guaranteed dependency.

### Assumptions
- A live GitHub run behaves like the extracted "Validate structure" shell; the person checks it under Signoff.

### Edges found
- drift: the repo-root PR and issue templates still named `docs/sprintbias/DOC_STATE.md`; fixed in place.

### Files changed
- .github/workflows/sync-tasks-reusable.yml
- .github/workflows/sync-tasks-to-issues.yml
- .github/workflows/sync-status-to-label.yml
- .github/pull_request_template.md
- .github/ISSUE_TEMPLATE/task.md
- .github/ISSUE_TEMPLATE/bug_report.md
- .github/ISSUE_TEMPLATE/feature_request.md
- src/.github/workflows/sync-tasks-to-issues.yml
- docs/tests/test-github-sync.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed

# Task 813: Setup leaves a project's own GitHub files in place

**Feature**: none
**Created**: 2026-12-07
**Plan**: 56
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-setup-guard.sh
**Refined**: 0
**Reworked**: 0

## Problem

Setup treats a project's `.github/` as its own (`install_github_sync` and the `PLATFORM=none` cleanup in `setup.sh`). Proved on a scratch install:
- With sync on, every install and upgrade overwrites the project's own `ISSUE_TEMPLATE/bug_report.md` and `pull_request_template.md`, with no skip or warning.
- Declining sync on a fresh install deletes a project's own `.github/workflows/sync-tasks-to-issues.yml` ("opted out of sync").
- Answering no to sync on an upgrade prints "Skipped GitHub Issues sync" but leaves `PLATFORM=github-issues` and copies the workflows again.
- "Add all AI instructions (…Copilot)" does not create the Copilot file on the run that turns sync on.
- Neither setup's output nor the guide says to commit and push `.github/` and `docs/.platform-config`, so the first `sync --all` fails because the workflow is not on GitHub.

## Done when (automated)

- [x] Setup writes a GitHub template or workflow only when the file is absent or is SprintBias's own (carries its marker), and names each file it leaves alone: `bash docs/tests/test-setup-guard.sh`
- [x] Declining sync removes only SprintBias-marked workflow files: `bash docs/tests/test-setup-guard.sh`
- [x] Answering no on an upgrade turns sync off (`PLATFORM=none`) and says so: `bash docs/tests/test-setup-guard.sh`
- [x] The Copilot pointer is written on the same run that turns sync on: `bash docs/tests/test-setup-guard.sh`
- [x] Setup's closing lines with sync on, and the setup guide, name committing and pushing `.github/` and `docs/.platform-config` as the next step: `bash docs/tests/test-setup-guard.sh`

## Signoff (human)

## Notes

- Run setup in a scratch folder in the test (the GitHub sync answers piped in), as the audit did.
- Decided: the tests live in `docs/tests/test-setup-guard.sh`, because it already runs setup on the GitHub platform against a project's own files (its copilot case), and it keeps this task off the workflow test file the other members edit.
- Decided: a `.github/` file counts as SprintBias's own when it carries "SprintBias", or a product name it shipped under before (`sprint.md`, `5daydocs`), because every shipped workflow and template already names it, so installs from older versions keep updating with no new marker.
- Consequence: on an upgrade with sync on, More options asks "Keep GitHub Issues sync?" with yes as the default, was "Enable GitHub Issues sync?" with no as the default, because pressing Enter through More options must never switch a working sync off.

## References

setup.sh
docs/guides/github-projects-setup.md

## Grounding

**Touching:** setup.sh, docs/guides/github-projects-setup.md, docs/tests/test-setup-guard.sh, CHANGELOG.md
**Uses:** src/.github/, docs/sprintbias/lib.sh

**Sources:** `setup.sh` (installer: `install_github_sync`, the `PLATFORM=none` cleanup, the AI dotfile pass, More options, closing summary), `CONTRIBUTING.md` (repo map: `src/.github/` ships, `setup.sh` installs), `docs/guides/github-projects-setup.md` (the person's sync setup steps), `docs/guides/running-tests.md` (unit-script contract)
**Standards:** `docs/sprintbias/guides/doc-style.md` → the setup guide's added step; `docs/sprintbias/guides/build.md` → ## Every change for the setup prompts
**Terms:**
- None.
**Conflicts:**
- `docs/guides/github-projects-setup.md` says setting `PLATFORM="none"` and re-running setup "removes the two workflow files"; with this task setup removes only marked ones → the guide says it removes SprintBias's own sync workflows and names any it keeps.
- Task 811 also edits `docs/guides/github-projects-setup.md` → Touching holds the two apart; this task's edit stays in the opt-in and turn-off paragraphs.


## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked in `setup.sh`:
- `install_github_sync` and the src/ walk copy every `src/.github/` file through `safe_copy` (`cp -f`), with no check for a project's own file.
- The `PLATFORM=none` cleanup removes `sync-tasks-to-issues.yml` and `sync-status-to-label.yml` by name, marked or not.
- The More options sync prompt asks "Enable GitHub Issues sync?" (default no) on upgrades too; "no" prints "Skipped" and leaves `PLATFORM` as it was.
- `NEED_CREATE` is built before More options while `PLATFORM` is still `none`, so the Copilot file is skipped on the run that turns sync on.
- Neither the closing summary nor the guide names committing and pushing `.github/` and `docs/.platform-config`.
- Every shipped `src/.github/` file already carries "SprintBias", so the marker check needs no new marker.

### Remaining work
- One helper decides whether a `.github/` file is SprintBias's own (absent, or carries SprintBias / sprint.md / 5daydocs); the copy paths use it and print "Kept <file> (your own)" for the rest.
- The `PLATFORM=none` cleanup removes only marked workflows and names any it keeps.
- On an upgrade with sync on, More options asks "Keep GitHub Issues sync?" (default yes); no writes `PLATFORM="none"`, removes the marked workflows, and says sync is off.
- The Copilot pointer joins `NEED_CREATE` when sync turns on in the same run.
- With sync on, the closing lines and the setup guide name committing and pushing `.github/` and `docs/.platform-config` before the first `sync --all`.
- Add the cases to `docs/tests/test-setup-guard.sh`, with setup run in a scratch folder and the answers piped in.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Setup now writes a `.github/` file only when it is absent or SprintBias's own, names each file it keeps, turns sync off on an upgrade's no, writes the Copilot pointer the run sync turns on, and names commit-and-push as the next step.

Tests run: `bash docs/tests/test-setup-guard.sh` (102 passed), `bash docs/tests/test-setup-detection.sh` (230 passed), `bash docs/tests/test-commands.sh` (all surfaced).

### Decided
- Decided: fixed setup reads docs/.platform-config's PLATFORM value with quotes and CR stripped, so a hand-edited PLATFORM=none (unquoted or single-quoted) turns sync off, because the old `cut -d'"'` read the whole line, kept sync on, reinstalled the workflows and wrote PLATFORM="PLATFORM=none" — the guide's own turn-off path
- Decided: one `install_github_files` pass after the src/ walk installs every `.github/` file (the walk skips them), and `install_github_sync` calls it, because two copy paths were how the overwrite slipped in twice.
- Decided: an unchanged `.github/` file is left untouched (`cmp -s`), and the commit-and-push line prints only when sync turned on this run or a `.github/` file changed, because repeating it on every upgrade is noise.
- Decided: setup reads `docs/.platform-config`'s value with its quotes stripped (`PLATFORM=none`, `PLATFORM='none'`, CRLF), because the guide's turn-off path is a hand edit and an unquoted `none` kept sync on and wrote `PLATFORM="PLATFORM=none"`.
- Decided: declining sync removes only the two sync workflows (marked), and leaves the issue/PR templates, because the templates do no harm without sync and the task scopes removal to workflows.
- Consequence: on an upgrade with sync on, More options asks "Keep GitHub Issues sync?" with yes as the default, was "Enable GitHub Issues sync?" with no as the default, because pressing Enter through More options must never switch a working sync off.
- Consequence: setup prints "Kept <file> (your own)" for a project's own `.github/` file and "Removed <file> (sync is off)" (was "opted out of sync"), because the person sees what setup left and why.

### Edges found
- Ownership: a project file that itself mentions "SprintBias" counts as SprintBias's own and is updated; accepted per the marker decision in ## Notes.
- Flow: a fresh install asks no "continue" question, so scripted answers start at the agent door; the test follows that.
- Upgrade: a no to Keep runs after the walk already refreshed marked templates; the workflows go and the templates stay.

### Tests guard
- `test-setup-guard.sh` section 7: own templates kept and named; absent ones and workflows written; Copilot pointer on the turn-on run; commit-and-push line on turn-on and silent on an unchanged upgrade; Enter keeps sync; no writes `PLATFORM="none"`, says so, removes the marked workflow, keeps and names an own one; a later run stays off; a fresh decline keeps an own workflow and removes a marked one; the guide names the step.

### Files changed
- setup.sh
- docs/guides/github-projects-setup.md
- docs/tests/test-setup-guard.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-setup-guard.sh · pass

**Breaker**: 9 cases tried · polish

**Polished**: 2026-12-07 · 9 fixed · 0 filed

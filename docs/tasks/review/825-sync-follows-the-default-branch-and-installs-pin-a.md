# Task 825: Sync follows the default branch and installs pin a release

**Feature**: none
**Created**: 2026-12-07
**Plan**: 58
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-sync.sh, docs/tests/test-setup-guard.sh, docs/tests/test-github-sync.sh, docs/tests/test-release-tag.sh
**Refined**: 0
**Reworked**: 0

## Problem

Two hard-coded names make GitHub sync fragile. `sync.sh` refuses any branch but `main`, and the installed callers trigger only on `main`, so a project whose default branch is `master` or `trunk` cannot sync. Every install calls the reusable workflows at `jnun/sprintbias/…@main`, so one bad push to this repo's main breaks sync for every project at once, and a project gets workflow changes it never updated to.

## Done when (automated)

- [x] `sync.sh` works on the repository's default branch (read from `origin/HEAD`, `main` when unknown) and names that branch in its messages: `bash docs/tests/test-sync.sh`
- [x] The installed task-sync caller drops its `branches: [main]` filter and its job runs only when `github.ref_name` equals `github.event.repository.default_branch`: `bash docs/tests/test-github-sync.sh`
- [x] Setup writes the callers with `uses: jnun/sprintbias/…@v<installed VERSION>` when that tag exists on GitHub, and `@main` with one line saying so when it does not: `bash docs/tests/test-setup-guard.sh`
- [x] `release.sh`'s closing lines print `git tag v<VERSION>` after the commit line and `git push origin main v<VERSION>`, and `./release.sh --dry-run` prints the same lines with the previewed version: `bash docs/tests/test-release-tag.sh`
- [x] The installed callers' header comment says they run the release the project installed and update when `./setup.sh` re-runs: `bash docs/tests/test-setup-guard.sh`

## Signoff (human)

## Notes

- Decided (the maintainer asked for this pin, 2026-12-07): installs pin the release they installed, because one bad push to main should never break every project at once; workflow fixes reach a project when it re-runs `./setup.sh`, the same as the framework.
- Decided: setup checks the tag with `git ls-remote --tags` and falls back to `@main`, because a release whose tag was not pushed must not leave a project with a workflow GitHub cannot find.
- Pushing the tag stays the maintainer's step (`release.sh` prints it); see CLAUDE.md human-owned actions.
- Decided: `release.sh` prints the tag command and creates no tag, because the release commit is the maintainer's and does not exist yet when `release.sh` ends; a tag made then would point at the previous commit.
- Decided: the caller reads the default branch from the push event (`github.event.repository.default_branch`), because a name written at install time goes stale when a project renames its branch.
- Decided: `STATUS_FOLDERS` stays a fixed list in the task sync, because a checkout can lack an empty stage folder or carry the retired `blocked/`, and the pinned caller already ties the list to the installed release; `test-github-sync.sh` keeps pinning it.
- Consequence: an installed project's sync workflows call SprintBias at the tag of the release it installed, was `@main` for every project, because one bad push to main should never break every project at once.
- `docs/tests/test-release-tag.sh` is new: it runs `./release.sh --dry-run`, which changes no files, and checks the printed tag and push lines.
- Decided: the closing lines live in one function that the real run and `--dry-run` both call, because `--dry-run` exits before the closing block today and the test then proves the real lines without a release.
- Decided: setup writes the pin by rendering the shipped caller (`@main` → `@v<VERSION>`) before its `cmp -s` check in `install_github_files`, because the shipped `src/.github/` files stay version-free and a re-run with an unchanged render writes nothing.
- Decided: the tag check runs `git ls-remote --tags` with `GIT_TERMINAL_PROMPT=0` and treats any failure (offline, no git, slow network) as "no tag", because the check is a helper step and never stops an install; `test-setup-guard.sh` stubs `git` on `PATH` for the tag-found and tag-missing cases.
- Decided: this repo's own `.github/workflows/` callers take the default-branch condition and keep `@main`, because SprintBias runs its own latest reusable workflows.
- Decided: `sync.sh` resolves the default branch once (`git symbolic-ref --short refs/remotes/origin/HEAD`, stripped of `origin/`, `main` when unset) and uses it for the branch check, the ahead count and the push, because one name read once keeps the three in step.

## References

docs/sprintbias/scripts/sync.sh
setup.sh
release.sh
src/.github/workflows/sync-tasks-to-issues.yml
src/.github/workflows/sync-status-to-label.yml
.github/workflows/sync-tasks-reusable.yml

## Grounding

**Touching:** docs/sprintbias/scripts/sync.sh, setup.sh, release.sh, src/.github/workflows/sync-tasks-to-issues.yml, src/.github/workflows/sync-status-to-label.yml, .github/workflows/sync-tasks-to-issues.yml, .github/workflows/sync-status-to-label.yml, docs/tests/test-sync.sh, docs/tests/test-setup-guard.sh, docs/tests/test-github-sync.sh, docs/tests/test-release-tag.sh, docs/guides/github-projects-setup.md, docs/guides/github-label-project-sync.md, docs/sprintbias/help/sync.md, .github/workflows/sync-tasks-reusable.yml, CONTRIBUTING.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, src/VERSION, docs/tests/run-all.sh

**Sources:** `docs/project.md` (CI: `.github/workflows/` sync only; Deploy: `release.sh` and push are the maintainer's), `CONTRIBUTING.md` (repo map: `src/.github/` ships, edited in `src/`; `release.sh` and `setup.sh` never ship), `docs/guides/github-projects-setup.md` (how a project turns sync on).
**Standards:** `CLAUDE.md` → Human-owned actions (`release.sh` prints the tag and push, runs neither); `CONTRIBUTING.md` → Making a change (CHANGELOG bullet, tests run); `docs/sprintbias/guides/build.md` → Every change (helper steps never block the main flow).
**Terms:**
- None.
**Conflicts:**
- `src/.github/workflows/sync-tasks-to-issues.yml` header says engine updates arrive "automatically without re-copying this file", which the pin reverses → the header is rewritten to say updates arrive with `./setup.sh`.
- `release.sh --dry-run` exits before the closing lines the test must read → both runs share one closing-lines function (Notes).
- #824 touches `setup.sh`, `sync.sh`, `test-sync.sh`, `test-setup-guard.sh` and the guide → the two run in sequence by Touching; neither needs the other's result, so no Depends on.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/scripts/sync.sh` hard-codes `main` in the branch check, `git rev-list … main --not --remotes=origin` and `git push -q origin main`.
- `src/.github/workflows/sync-tasks-to-issues.yml` filters `branches: [main]` and both callers use `jnun/sprintbias/…@main`; the repo's own `.github/workflows/` callers are byte-identical copies.
- `setup.sh` `install_github_files` copies `src/.github/` byte for byte, with no version rendering or tag check.
- `release.sh` closes with `git add -A` and `git commit` lines only; `--dry-run` exits before them; `docs/tests/test-release-tag.sh` does not exist.

### Remaining work
- `sync.sh`: resolve the default branch from `origin/HEAD` (`main` fallback) and use it in the check, ahead count, push and messages; cover `master` in `test-sync.sh`.
- Callers: drop `branches: [main]`, add the job `if:` on `github.event.repository.default_branch`, rewrite the header comment; mirror the condition into this repo's `.github/workflows/` callers.
- `setup.sh`: render `@v<VERSION>` when `git ls-remote --tags` finds the tag, else `@main` plus one line; tests stub `git` for both cases.
- `release.sh`: one closing-lines function printing `git tag v<VERSION>` and `git push origin main v<VERSION>`, called by the real run and `--dry-run`; new `docs/tests/test-release-tag.sh`.
- Update `docs/guides/github-projects-setup.md` and add a `CHANGELOG.md` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh sync` and the installed task-sync caller follow the repository's default branch, setup pins the installed callers to the release tag (`@main` with one line when GitHub lacks it), and `release.sh` prints the tag and push for real and dry runs.

Tests run: `bash docs/tests/test-sync.sh` (79 passed), `bash docs/tests/test-setup-guard.sh` (120 passed), `bash docs/tests/test-github-sync.sh` (155 passed), `bash docs/tests/test-release-tag.sh` (6 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh` (pass).

### Decided
- Decided: fixed allow-listed setup's `git ls-remote --tags` on the SprintBias repo, because it reads a public release tag over the network and touches no local repo, which the files-only guard protects (suite failure setup.sh:943)
- Consequence: an installed project's sync workflows call SprintBias at the tag of the release it installed, was `@main` for every project, because one bad push to main should never break every project at once.
- Decided: the "@main" fallback line is a plain step line (`msg_step`), because a warning repeats in setup's closing summary and the task asks for one line.
- Decided: the shipped callers keep `@main` in `src/` and in this repo's `.github/workflows/` (byte-identical, as `test-github-sync.sh` pins); their header says the tag is on `uses:` "or main when setup found no tag", which stays true for this repo too.
- Decided: the job condition is `github.ref_name == github.event.repository.default_branch` alone, because a `workflow_dispatch` payload also carries `repository`, so **Run workflow** on the default branch still runs.
- Decided: the tag check adds `GIT_HTTP_LOW_SPEED_LIMIT`/`GIT_HTTP_LOW_SPEED_TIME` so a stalled network gives up in about 10 seconds; macOS ships no `timeout`.
- Decided: the reusable task workflow's header, `help/sync.md`, `github-label-project-sync.md` and `CONTRIBUTING.md` step 6 were updated in step, because each named `main` or "updates arrive automatically".
- Decided (polish): test-files-only.sh allow-lists setup's `git ls-remote --tags` on the SprintBias repo, because it reads a public tag over the network and touches no local repo; help/sync.md was trimmed to keep the help pages at 11000 words.

### Edges found
- default branch: no `origin/HEAD` (a repo pushed with `-u`, never cloned) reads as `main`; the guide names `git remote set-head origin -a`.
- re-run: a re-run with the same pin writes nothing and prints no commit-and-push line.

### New tests guard
- `test-sync.sh` master case: sync refused every branch but `main`.
- `test-github-sync.sh` caller checks: a `branches: [main]` filter kept other default branches from syncing.
- `test-setup-guard.sh` pin cases (stub `git ls-remote`): installs calling `@main` for every project, and a missing tag leaving a workflow GitHub cannot find.
- `test-release-tag.sh`: a release whose tag line was never printed, and `--dry-run` drifting from the real closing lines.

### Files changed
- docs/sprintbias/scripts/sync.sh
- docs/sprintbias/help/sync.md
- setup.sh
- release.sh
- src/.github/workflows/sync-tasks-to-issues.yml
- src/.github/workflows/sync-status-to-label.yml
- .github/workflows/sync-tasks-to-issues.yml
- .github/workflows/sync-status-to-label.yml
- .github/workflows/sync-tasks-reusable.yml
- docs/tests/test-sync.sh
- docs/tests/test-setup-guard.sh
- docs/tests/test-github-sync.sh
- docs/tests/test-release-tag.sh
- docs/guides/github-projects-setup.md
- docs/guides/github-label-project-sync.md
- CONTRIBUTING.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-sync.sh && bash docs/tests/test-setup-guard.sh && bash docs/tests/test-github-sync.sh && bash docs/tests/test-release-tag.sh · pass

**Breaker**: 34 cases tried · polish

**Polished**: 2026-12-08 · 5 fixed · 0 filed

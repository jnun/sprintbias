# Task 814: sync completes or changes nothing

**Feature**: none
**Created**: 2026-12-07
**Plan**: 56
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

`./sprint.sh sync` (docs/sprintbias/scripts/sync.sh) can stop halfway, though its help page says a run completes or changes nothing.
- `--all` checks only that `gh` exists, not that it is logged in or that the workflow is on GitHub, so it pushes and then fails at `gh workflow run`.
- A rejected push leaves a local commit, and the rerun says "No task changes".
- `git commit` with no paths also commits anything else the person had staged.
- `sync` never reads `docs/.platform-config`, so with sync not installed it still pushes and promises "GitHub Actions will update issues".
- A task moved with plain `mv` was staged only at its new path; the working tree's `git add -A -- "$DIR"` in `sync.sh` stages both sides, and no test proves it yet.

## Done when (automated)

- [x] Before any commit, `sync` checks every precondition it will need (sync installed, `gh` logged in for `--all`, a remote) and stops with one line naming the missing one: `bash docs/tests/test-sync.sh`
- [x] `sync` commits only the task files and state file it staged; other staged changes stay staged and uncommitted: `bash docs/tests/test-sync.sh`
- [x] After a rejected push, a rerun pushes the waiting commit instead of reporting no changes: `bash docs/tests/test-sync.sh`
- [x] A task moved with plain `mv` lands on the remote in one folder only: `bash docs/tests/test-sync.sh`

## Signoff (human)

## Notes

- `docs/tests/test-sync.sh` is new: a scratch repo with a local bare remote and a fake `gh`.
- `sync` is the person's command; the test runs it only against its own scratch remote.
- Decided: one preflight block before any staging checks the git repo, `main`, `origin`, sync installed, and for `--all` that `gh auth status` passes and `gh workflow view sync-tasks-to-issues.yml` finds the workflow, because every stop then happens before a change.
- Decided: `sync` commits with `git commit -- <the task paths and state file it staged>`, because a pathspec commit leaves the person's other staged work staged.
- Decided: when local `main` is ahead of `origin/main`, `sync` pushes it and names the commit count, even with nothing new to stage, because a rerun after a rejected push must finish the job.
- Consequence: `./sprint.sh sync` stops with one line naming `./setup.sh` (More options) when GitHub sync is not installed, was: it committed and pushed task files and promised an issue update, because a sync with no workflow behind it is a promise it cannot keep.

## References

docs/sprintbias/scripts/sync.sh
docs/sprintbias/help/sync.md

## Grounding

**Touching:** docs/sprintbias/scripts/sync.sh, docs/sprintbias/help/sync.md, docs/tests/test-sync.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, sprint.sh, docs/.platform-config (written by setup.sh)
**Sources:** `DOCUMENTATION.md` (manual; lists `./sprint.sh sync`), `docs/sprintbias/help/_registry` (command catalog; `sync [--all]` unchanged), `docs/guides/running-tests.md` (unit-script contract for the new test), `CLAUDE.md` (## Human-owned actions: `sync` is the person's)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for `test-sync.sh`; `docs/sprintbias/guides/doc-style.md`, for the help page; error lines follow the existing `sync.sh` form (one red line naming the command that fixes it)
**Terms:**
- None.
**Conflicts:**
- `help/sync.md` says a run "completes or changes nothing", but `sync.sh` checks only that `gh` exists → the work makes the code keep the help page's promise and updates the help page's Requirements and exit-code list to name each precondition.
- `sync` is human-owned per `CLAUDE.md`, but the test must run it → `test-sync.sh` runs it only inside a scratch repo with a local bare remote and a fake `gh` on `PATH`, never against this repo.
- The `git add -A -- "$DIR"` fix for a plain-`mv` move is already in the working tree, uncommitted, with no test → the work keeps it and adds the test that proves it.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/scripts/sync.sh` checks the git repo, `main` and `origin` before staging, and for `--all` checks that `gh` is on `PATH` (`command -v gh`) before any commit.
- The staging loop runs `git add -A -- "$DIR"` (working-tree change, not yet committed), so a task moved with plain `mv` stages both its old and new path; nothing tests it yet.
- None of the four Done when outcomes is fully met: there is no `gh auth status` or workflow check, no `docs/.platform-config` read, `git commit` takes no pathspec, and `STAGED -eq 0` exits "No task changes" even when `main` is ahead of `origin/main`.
- `docs/tests/test-sync.sh` does not exist. `run-all.sh` picks up any new `test-*.sh` on its own. `test-files-only.sh` already skips `sync.sh` and `help/sync.md` by design.

### Remaining work
- One preflight block before staging: git repo, `main`, `origin`, `PLATFORM="github-issues"` in `docs/.platform-config` (else one line naming `./setup.sh`), and for `--all`, `gh auth status` and `gh workflow view sync-tasks-to-issues.yml`.
- Commit with a pathspec that lists only the task paths and state file `sync` staged, so the person's other staged work stays staged.
- When local `main` is ahead of `origin/main` (the remote-tracking ref) and nothing new is staged, push and name the commit count.
- Write `docs/tests/test-sync.sh`: a scratch repo, a bare remote, a fake `gh`. Cover each missing precondition (exit 1, no new commit), the unrelated staged file, a rejected push and then a rerun (use a pre-receive hook that rejects once), and a plain-`mv` move that lands in one folder only on the remote.
- Update `help/sync.md` (Requirements, exit codes) and add a `### Changed` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `./sprint.sh sync` checks every precondition before staging, commits only the task paths and state file it staged, pushes a commit a rejected push left behind, and `docs/tests/test-sync.sh` proves each case against a scratch repo with a bare remote and a fake `gh`.

Tests run: `bash docs/tests/test-sync.sh` (47 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-files-only.sh`. Run against the last committed `sync.sh`, `test-sync.sh` fails 19 checks.

### Decided
- Decided: fixed the waiting-commit line now reads "N commit(s) waiting for origin", because the commits ahead may be the person's own, not left "from an earlier run"
- Decided: fixed docs/.platform-config is read as setup.sh reads it (quotes, spaces, \r stripped), because a hand-edited `PLATFORM=github-issues` kept sync on for setup but sync said "not installed"
- Decided: fixed the commit pathspec is read with `git diff --cached --name-only -z`, because git quotes a non-ASCII task name and `git commit -- "<quoted>"` failed with "pathspec did not match"
- Decided: fixed a commit stopped by a git hook now restores the index sync found and exits 1 with one line, because sync's own `git add` left task files staged under set -e, breaking "completes or changes nothing"
- Decided: fixed the rejected-push line now names `git pull --rebase --autostash origin main && ./sprint.sh sync`, because without --autostash the pull refuses while the person's other work is staged (sync leaves it staged by design)
- Decided: one preflight block before any staging checks the git repo, `main`, `origin`, `PLATFORM="github-issues"` in `docs/.platform-config`, and for `--all` that `gh` is on PATH, `gh auth status` passes and `gh workflow view sync-tasks-to-issues.yml` finds the workflow, because every stop then happens before a change.
- Decided: the commit takes a pathspec built from `git diff --cached --name-only --no-renames` over the five stage folders and `docs/sprintbias.state`, because `--no-renames` lists both sides of a move and the person's other staged work stays staged.
- Decided: commits waiting for origin are counted with `git rev-list --count main --not --remotes=origin`, because it also works when no `origin/main` ref exists yet.
- Decided: a rejected push exits 1 with one line naming `git pull --rebase --autostash origin main && ./sprint.sh sync`, because the commit stays on main, the rerun pushes it, and without `--autostash` the pull refuses while the person's other work is staged.
- Decided: a commit a git hook stops restores the index `sync` found (`git write-tree` before staging, `git read-tree` after) and exits 1 with one line, because a project's pre-commit hook must not leave task files staged by a run that changed nothing.
- Decided: the commit pathspec is read with `git diff --cached --name-only -z`, because git quotes a non-ASCII file name in plain output and the quoted name matches no file.
- Decided: `docs/.platform-config` is read as setup reads it (quotes, spaces and `\r` stripped), because a hand edit `PLATFORM=github-issues` keeps sync on for setup and must for `sync` too.
- Consequence: `./sprint.sh sync` stops with one line naming `./setup.sh` (More options) when GitHub sync is not installed, was: it committed and pushed task files and promised an issue update, because a sync with no workflow behind it is a promise it cannot keep.

### Edges found
- precondition: `--all` with `gh` present but logged out, or with the workflow not yet on GitHub, pushed and then failed at `gh workflow run`; now stops first.
- state: a rejected push left a local commit and the rerun said "No task changes"; now pushes it.
- scope: a plain `git commit` swept in unrelated staged files; now pathspec-only.
- move: the committed `git add "$DIR"/*.md` already staged a plain-`mv` deletion, because git reads the unmatched glob as a pathspec; the working tree's `git add -A -- "$DIR"` states it plainly, and Test 8 guards the outcome.

### Tests guard
- `docs/tests/test-sync.sh` Tests 1–5: each missing precondition exits 1 with one line, no commit, nothing staged, remote unchanged.
- Test 6: unrelated staged work stays staged and out of the sync commit.
- Test 7: a rerun after a rejected push (pre-receive hook rejects once) pushes the waiting commit.
- Test 8: a plain-`mv` move lands on the remote in `review/` only.
- Tests 9–10: `--all` happy path runs the workflow; nothing to sync changes nothing.

### Files changed
- docs/sprintbias/scripts/sync.sh
- docs/sprintbias/help/sync.md
- docs/tests/test-sync.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-sync.sh · pass

**Breaker**: 10 cases tried · polish

**Polished**: 2026-12-07 · 9 fixed · 0 filed

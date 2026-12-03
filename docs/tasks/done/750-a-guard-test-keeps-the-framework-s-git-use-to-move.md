# Task 750: A guard test keeps the framework's git use to moves and deletes

**Feature**: none
**Created**: 2026-12-01
**Plan**: 49
**From plan**: none
**Depends on**: 744, 745, 746, 747, 748, 749
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-files-only.sh
**Refined**: 0
**Reworked**: 0

## Problem

The framework kept slipping git calls back in: moves, staging, restores and state reads each crept in through a different command, and several sweeps missed some. Once 744-749 land, one guard has to keep it that way. The file system is the source of truth; git is the person's record, kept by hand or automated. The framework keeps git informed of its own moves and deletes (`git mv SRC DEST || mv SRC DEST`, `git rm PATH || rm PATH`) and does nothing else in git: it never stages a new file, commits, stashes, restores from git, or decides state from git, so it never makes a mess of the person's work or trusts a narrator that can be behind the files.

## Done when (automated)

- [x] `docs/tests/test-files-only.sh` greps `docs/sprintbias/`, `sprint.sh`, `setup.sh`, `DOCUMENTATION.md`, `GETSTARTED.md`, the `docs/*/.TEMPLATE-*` files and `src/.github/` and finds no git command outside `scripts/sync.sh` and `help/sync.md`, the move and delete forms (`git mv … || mv …`, `git rm … || rm …`), the read-only listers (`git ls-files -co --exclude-standard`, `git hash-object`, `git rev-parse` to detect a work tree) and a short allow-list in the test, each entry with its reason (prose that names the person's own git use, such as "the human commits" in `guides/crew.md`, git hooks in `guides/audit.md`, a clean git tree in `help/config.md`, the learn demo's `git status --short` and `git diff` beats in `learning/example.py` that show the person's own review (kept by 744), and `git diff` as the person's own check in `GETSTARTED.md`) (`bash docs/tests/test-files-only.sh`)
- [x] The grep fails on a planted call: a fixture line such as `git add x`, `git stash create`, `git show HEAD:x` or `git diff --name-only HEAD` in a scratch copy of a scanned file makes the guard report that file and line (`bash docs/tests/test-files-only.sh`)
- [x] The same test runs `history record`, `polish` (stub AI, a reverted fix) and a `setup.sh` upgrade alongside the commands 745 covers, in a repo holding a staged and an uncommitted change, and HEAD, every ref and the stash list match before and after, the person's staged change is as it was, and no new file is staged (the index gains only renames and removals of files the command moved or deleted) (`bash docs/tests/test-files-only.sh`)
- [x] `bash docs/tests/test-commands.sh` passes, and so do the neighbor tests of 745-749 (`bash docs/tests/test-create.sh`, `bash docs/tests/test-polish-routing.sh`, `bash docs/tests/test-history.sh`, `bash docs/tests/test-setup-guard.sh`)

## Signoff (human)

## Notes

- Decided: the guard is a grep plus a git-state comparison in one test, because the grep catches a new call before it runs and the comparison catches one the grep's words miss.
- Decided: the grep matches git used as a command (`git <subcommand>` in code and inline code), not words such as `.gitignore`, `gitignored` or `.gitkeep`, because those name files the framework writes, not git calls.
- Decided: the full suite (`run-all.sh`) leaves this task's Done when and runs at plan close (`ship plan:N`), because `CONTRIBUTING.md` step 2 gives the full suite to plan close and the maintainer; a task's worker runs its own test and neighbors.
- Decided: this task extends the `test-files-only.sh` that 745 creates rather than writing a second guard file, because one test owns the files-only rule.
- Decided: an allow-list entry names a file and a fixed phrase, not a whole file, because a whole-file pass would hide a new call landing in the same file.

## References

- docs/tests/test-files-only.sh

## Grounding

**Touching:** docs/tests/test-files-only.sh

**Sources:** `CONTRIBUTING.md` (repo map: which paths ship and so get scanned), `docs/guides/running-tests.md` (unit-script contract: sandboxed mktemp project, stub AI CLI, `Results: N passed, M failed`), `DOCUMENTATION.md` (the manual's files-are-the-source-of-truth rule from 744)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for the test's shape; `CONTRIBUTING.md` → Making a change step 2, for which tests a task runs
**Terms:**
- None.
**Conflicts:**
- The task listed `bash docs/tests/run-all.sh` under Done when; `CONTRIBUTING.md` step 2 runs the full suite once at plan close → Done when names this test, `test-commands.sh` and the 745-749 neighbors; the full suite runs at `ship plan:N`.
- 744-749 are not yet built: `setup.sh` still has `git add`, `git submodule deinit`, `git cat-file`/`git diff`; `polish-lib.sh` still has `git stash`/`git show`/`git cat-file`; `history.sh` still reads refs with `git ls-tree`; `lib.sh` still stamps and diffs from a commit → this task waits on them (its Depends on field) and the guard proves their result.
- `help/history.md` names "a git tag or commit" for `--since` → 748 narrows `--since` to a date and removes that wording, so it needs no allow-list entry.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-files-only.sh` does not exist yet; 745 creates it with the `newtask`/`newbug`/`newplan`/`work`/`ship`/`plan start`/`plan done` state comparison.
- Shipped git calls today beyond moves/deletes and `sync.sh`: `git add` in `setup.sh` and `create-idea.sh`/`create-feature.sh`; `git stash`/`git show`/`git cat-file`/`git diff` in `polish-lib.sh`; `git ls-tree` and refs in `history.sh`; `git restore` text and `git hash-object` in `plan-think.sh`; `git rev-parse --short HEAD`, `git cat-file`, `git diff` in `lib.sh` (~1453, ~1664); `git submodule deinit` in `setup.sh` (~2002). Each is owned by one of 745-749.
- `run-all.sh` picks up any `docs/tests/test-*.sh`, so the guard joins the suite with no edit.

### Remaining work
- Add the grep guard to `test-files-only.sh` over the shipped paths, with the move/delete forms, read-only listers, `sync` and a reasoned file-plus-phrase allow-list.
- Add a planted-call case that proves the grep reports file and line.
- Extend the git-state comparison to `history record`, `polish` (stub AI) and a `setup.sh` upgrade in a repo holding a staged and an uncommitted change.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `test-files-only.sh` now greps every shipped file for git commands outside sync, moves, deletes, the read-only listers and a reasoned allow-list, proves a planted call is reported by file and line, and runs `history record`, a reverting `polish` and a `setup.sh` upgrade under the git-state comparison.

Tests run: `bash docs/tests/test-files-only.sh` (60 passed), `bash docs/tests/test-commands.sh`, `test-create.sh` (117), `test-polish-routing.sh` (28), `test-history.sh` (61), `test-setup-guard.sh` (74), all green; shellcheck clean.

### Decided
- Decided: fixed the guard knows cherry, count-objects, credential, difftool, hook, mergetool, replay, var, verify-commit and verify-tag, because each passed the scan unreported (replay writes refs, hook runs hooks, the rest read state from git)
- Decided: fixed the guard reports a Python argv list with options before the subcommand (`["git", "-C", d, "add", "x"]`), because the argv pattern only matched "git" directly beside its subcommand
- Decided: fixed the guard reports a git call continued over lines with a trailing backslash (`git \` then `add x`), at its first line,, because the per-line scan never saw the subcommand
- Decided: fixed the guard reports `git hash-object -w`, because the hash-object allow pattern passed a write to the object store as a read-only lister
- Decided: fixed the guard now reports `git stage` (alias of add), `git --git-dir PATH add`, `git --work-tree PATH commit`, `git -P log` and hyphenated subcommands (`checkout-index`, `merge-file`, …), because each planted form passed the scan unreported, so a staging or restore call written that way could ship
- Decided: `git mv` and `git rm` pass anywhere on a line (not only beside `|| mv` / `|| rm`), except `git rm --cached`, because prompt prose, comments and `elif` branches name the move without its fallback on the same line, and both forms only move or delete; `--cached` touches the index without deleting, so it is reported.
- Decided: the grep knows git's subcommand names and matches `git [global options] <subcommand>` plus the argv form `"git", "<subcommand>"`, because English after "git" ("git keeps history", "git hooks", "a clean git tree") is no call; the `guides/audit.md`, `help/config.md` and `guides/crew.md` prose the task names never matches, so it needs no allow-list entry.
- Decided: the allow-list holds four entries (the learn demo's `git status --short` and "one git diff to review", `GETSTARTED.md`'s `git diff # check the change`, and `setup.sh`'s `git ls-files --error-unmatch "$old"`, which picks git mv for a tracked project map), and an entry that clears no line fails the test, because a stale entry would quietly widen the guard.
- Decided: the planted-call check scans a scratch copy shaped like the repo (lib.sh, a template, GETSTARTED.md, the learn demo, sync.sh), because planting in the live tree would race other agents.
- Decided: the polish case uses a stub lane that breaks a tracked file and adds an untracked one with a test that fails, so the run reaches the revert path end to end; the setup case upgrades with the installer built from live `docs/` (`lib-release-src.sh`) and a committed retired template, so its delete is checked as an index removal.

- Decided: the guard also catches `git stage` (git's alias for `add`), global options with a separate value (`--git-dir PATH`, `--work-tree PATH`), capital short flags (`-P`) and hyphenated subcommands (`checkout-index`, `merge-file`, `filter-branch`, …), matched longest first, because polish planted each one and the earlier pattern let every one through.
- Decided: fixed the guard now reports `git hash-object -w` (a write to the object store behind the allowed reader), argv lists with options (`["git", "-C", d, "add"]`), a call split by a trailing backslash (reported at its first line), and `cherry`, `count-objects`, `credential`, `difftool`, `hook`, `mergetool`, `replay`, `var`, `verify-commit`, `verify-tag`, because polish round 2 planted each and the scan passed it unreported; the live tree still scans clean.

### Files changed
- docs/tests/test-files-only.sh

**Proof**: 2026-12-02 · bash docs/tests/test-files-only.sh · pass

**Breaker**: 24 cases tried · polish


**Polished**: 2026-12-02 · 10 fixed · 0 filed

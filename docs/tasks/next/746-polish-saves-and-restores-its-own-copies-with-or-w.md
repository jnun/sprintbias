# Task 746: Polish saves and restores its own copies, not git's

**Feature**: none
**Created**: 2026-12-01
**Plan**: 49
**From plan**: none
**Depends on**: none
**Dependents**: 750
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

`polish` saves the tree before a fix with `git stash create` and restores a failed fix with `git show <stash>:path`: git's object store serves as its backup. Its fix prompt sends agents to `git diff` to see changed code. The file system is the source of truth; git is the person's record, kept by hand or automated. The framework keeps git informed of its own moves and deletes (`git mv SRC DEST || mv SRC DEST`, `git rm PATH || rm PATH`) and does nothing else in git: it never stages a new file, commits, stashes, restores from git, or decides state from git, so it never makes a mess of the person's work or trusts a narrator that can be behind the files.

## Done when (automated)

- [ ] Before a pass, `polish` copies the files of its fingerprint list (tracked and untracked, ignored entries and `docs/tasks`, `docs/plans`, `docs/bugs`, `docs/tmp` left out) to its scratch folder, and `_sb_polish_restore` restores from that copy only; `git stash create`, `git cat-file` and `git show` are gone; tracked and untracked files end byte-identical after a reverted fix (`bash docs/tests/test-polish-routing.sh`)
- [ ] The fix prompt (~147) says "read them", not "git diff on those files" (`bash docs/tests/test-polish-routing.sh`)
- [ ] The stamp readers keep working: a fresh stamp still matches and a code change still makes it stale (`bash docs/tests/test-edge-cases.sh`, `bash docs/tests/test-polish-routing.sh`)
- [ ] Edge cases in the new test cases: a file the fix adds is removed on revert; a file the fix deletes comes back; a path with a space; an empty project list; a reported `/abs` or `../` path is left alone (`bash docs/tests/test-polish-routing.sh`)

## Signoff (human)

## Notes

- Decided: git serves polish only as a read-only lister of the files on disk (`git ls-files -co --exclude-standard`, `git hash-object`), because git is required, the listing is fast and it reads the files themselves; git's records (log, show, HEAD, stash, a commit's diff) never decide state.
- Decided: one listing (`git ls-files -co --exclude-standard`) feeds the fingerprint, the snapshot copy and the restore, because one list keeps the three in step; outside a git work tree polish keeps today's behavior, because git is required and a second, plain-walk lister would be code nobody needs.
- Decided: the snapshot copies every listed file with `cp -p` into the existing `mktemp -d` scratch folder, because polish runs once per plan and a full copy is the simplest restore that needs no git; a path not in the copy and present after the fix was added by it and is removed.

## References

- docs/sprintbias/scripts/polish-lib.sh (~34-50 fingerprint, ~275 restore, ~358 snapshot)

## Grounding

**Touching:** docs/sprintbias/scripts/polish-lib.sh, docs/tests/test-polish-routing.sh

**Sources:** `docs/project.md` (map; ## Known edges for polish routing), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps; CHANGELOG bullet for the user-facing change).
**Standards:** `docs/plans/49-the-files-are-the-source-of-truth.md` → ## Goal (git only for moves and deletes, read-only listing allowed); `docs/sprintbias/guides/test.md` → ## Edge cases (the revert cases above); `docs/sprintbias/guides/build.md` → ## Grounding.
**Terms:**
- None.
**Conflicts:**
- `test-polish-routing.sh` builds its fixture with `git init`/`git add`/`git commit` and has no restore case → the work adds restore cases to that git fixture; the fixture's own git setup is test scaffolding, not framework git use.

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked: `polish-lib.sh:35-50` fingerprints only inside git (returns empty outside); `:271-281` `_sb_polish_restore` falls back to `git cat-file`/`git show` on the `git stash create` snapshot; `:358-366` snapshot copies only untracked files and takes tracked ones from `git stash create`/HEAD; `:147` the lane prompt still says "one git diff on all those files". `test-polish-routing.sh` has no restore or non-git case.

### Remaining work
- One listing (`git ls-files -co --exclude-standard`) shared by the fingerprint, the snapshot and the restore.
- Snapshot copies every listed file; restore reads only the copy; drop `SB_POLISH_GIT`, `git stash create`, `git cat-file`, `git show`.
- Fix prompt says "read them".
- Restore cases in `test-polish-routing.sh`; CHANGELOG bullet under ## Unreleased.

### Questions for the developer
None — task is fully defined.


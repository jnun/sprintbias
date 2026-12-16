# Task 1009: Fix #990: bash docs/tests/test-files-only.sh fails

**Feature**: none
**Created**: 2026-12-16
**Plan**: 78
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #990
**Crew**: none
**Tests**: bash docs/tests/test-files-only.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-files-only.sh` exited 1, and again on its rerun alone. Fix what it reports: the code when the code is wrong, the test when the test is wrong. It is filed on #990 because its **Tests** runs it. Its failure lines:

        FAIL: no git call outside sync, moves, deletes, the listers and the allow-list (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: a clean scratch copy scans clean (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: a move continued over two lines stays allowed (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: sync.sh is the person's git step and stays out of the scan (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: words that name git files or git itself are no call (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
      Results: 62 passed, 5 failed

## Done when (automated)

- [x] `bash docs/tests/test-files-only.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/tasks/review/990-release-sh-installs-src-into-this-repo-the-way-set.md

## Grounding

**Touching:** docs/tests/test-files-only.sh
**Sources:** `setup.sh` (the installer; its unreleased-src stop message), `docs/tests/test-files-only.sh` (the git-call guard over shipped files)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-16 · fix pass round 4 of plan 78: `bash docs/tests/test-files-only.sh` exited 1, and again on its rerun alone:

```
        FAIL: no git call outside sync, moves, deletes, the listers and the allow-list (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: a clean scratch copy scans clean (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: a move continued over two lines stays allowed (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: sync.sh is the person's git step and stays out of the scan (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
        FAIL: words that name git files or git itself are no call (expected '', got 'setup.sh:1468: echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2')
      Results: 62 passed, 5 failed
```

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

## Questions

**Status: READY**

## Completed

**Summary**: The git-call guard's allow-list now clears the unreleased-src stop message in `setup.sh`, which only prints the person's `git checkout <tag>` step and runs no git.

Checks run: `bash docs/tests/test-files-only.sh` → 68 passed, 0 failed.

### Files changed
docs/tests/test-files-only.sh

### Decided
- Decided: fix the test, not the code, by one allow-list entry, because the flagged line (#990's new stop in `setup.sh`) is advice text naming the person's own step, the exact class the allow-list's FILE/PHRASE/REASON entries exist for; rewording a clear message to dodge the scan would make it worse for people.

### Edges found
- Guard scope: a git command quoted inside an `echo` hint reads as a call; the allow-list entry keeps it from failing, and an entry that stops matching fails the scan, so the list stays current.
- Neighbors: the guard's main scan read the installed `docs/sprintbias/` copy, not `src/`, so a `git push` added in `src/` passed until a release shipped it; it now scans `src/` as installed plus `setup.sh` (fixed, `docs/tests/test-files-only.sh:239`).

### Outside failures
- `bash docs/tests/test-tests-use-src.sh` — expected: every test reads `$SB_SRC`; actual: FAIL names `docs/tests/test-release-tag.sh:237` as loading the installed copy. → #1011

```
bash docs/tests/test-tests-use-src.sh   # Results: 26 passed, 1 failed
  FAIL: these test lines load the installed copy; use $SB_SRC (lib-src.sh) or mark a test of the installed copy:
      docs/tests/test-release-tag.sh:237: check "unreleased src/ on main: names the edited file" "$(grep -c '^    sprint.sh$' <<<"$OUT")" "1"
```

### Rules checked
- Done when met, Proof passed — pass (docs/tests/test-files-only.sh:245)
- Each check fails when the behavior it proves breaks — fail, fixed (docs/tests/test-files-only.sh:239)
- Each test case names the failure it guards — pass (docs/tests/test-files-only.sh:246)
- Each test sets up what it needs — pass (docs/tests/test-files-only.sh:241)
- Each Decided: line holds up — pass (docs/tests/test-files-only.sh:145)

**Breaker**: 6 cases tried · 1 fixed · 1 filed · $0.62

**Proof**: 2026-12-16 · bash docs/tests/test-files-only.sh · pass

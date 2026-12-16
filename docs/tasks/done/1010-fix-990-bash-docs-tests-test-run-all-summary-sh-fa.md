# Task 1010: Fix #990: bash docs/tests/test-run-all-summary.sh fails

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
**Tests**: bash docs/tests/test-run-all-summary.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-run-all-summary.sh` exited 1, and again on its rerun alone. Fix what it reports: the code when the code is wrong, the test when the test is wrong. It is filed on #990 because its **Tests** runs it. Its failure lines:

        FAIL: sb_release_src copies src/ as it stands, no overlay from the installed copy
      Results: 48 passed, 1 failed

## Done when (automated)

- [x] `bash docs/tests/test-run-all-summary.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/tasks/review/990-release-sh-installs-src-into-this-repo-the-way-set.md

## Grounding

**Touching:** docs/tests/test-run-all-summary.sh
**Sources:** `docs/tests/` (the test suite), `setup.sh` (the installer whose `sb_manifest_write` the release source uses)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work, a test fixture uses the real code path it guards.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-16 · fix pass round 4 of plan 78: `bash docs/tests/test-run-all-summary.sh` exited 1, and again on its rerun alone:

```
        FAIL: sb_release_src copies src/ as it stands, no overlay from the installed copy
      Results: 48 passed, 1 failed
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

## Completed

**Summary**: The release-stamp case now gives its fixture the real `setup.sh`, so `sb_release_src` can write the release manifest, and it checks that the manifest was written.

Cause: since #990, `sb_release_src` (`docs/tests/lib-release-src.sh`) sources the copied `setup.sh` and calls its `sb_manifest_write`; the test still wrote a one-line stub `setup.sh`, so the function was undefined (`sb_manifest_write: command not found`). The code is right; the test was wrong.

Checks run: `bash docs/tests/test-run-all-summary.sh` → 49 passed, 0 failed.

- [x] `bash docs/tests/test-run-all-summary.sh` passes.

### Files changed
docs/tests/test-run-all-summary.sh

### Decided
- Decided: fix the test, not the lib, because the lib writing the manifest through setup.sh's own function is #990's intended design and the stub setup.sh was a leftover from before it.
- Decided: the case also asserts `src/.release-manifest` is written, because that is what the real setup.sh is there for; it guards against sb_release_src returning 0 without a manifest.

### Edges found
- test-fixture: a stub `setup.sh` in a release fixture breaks any helper that sources the installer for its functions.

### Rules checked
- A test fixture uses the real code path it guards — pass (docs/tests/test-run-all-summary.sh:307)
- Each check fails when the behavior breaks — pass (docs/tests/test-run-all-summary.sh:310; a stub setup.sh makes sb_release_src return 1)
- Each test case names the failure it guards — pass (docs/tests/test-run-all-summary.sh:305)
- A test sets up its own data and runs without network or clock — pass (docs/tests/test-run-all-summary.sh:307)

**Breaker**: 5 cases tried · 0 fixed · 0 filed · $0.36

**Proof**: 2026-12-16 · bash docs/tests/test-run-all-summary.sh · pass

## Questions

**Status: READY**

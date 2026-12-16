# Task 1011: Fix #991: bash docs/tests/test-tests-use-src.sh fails

**Feature**: none
**Created**: 2026-12-16
**Plan**: 78
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #991
**Crew**: none
**Tests**: bash docs/tests/test-tests-use-src.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-tests-use-src.sh` exited 1, and again on its rerun alone. Fix what it reports: the code when the code is wrong, the test when the test is wrong. It is filed on #991 because its **Tests** runs it. Its failure lines:

        FAIL: these test lines load the installed copy; use $SB_SRC (lib-src.sh) or mark a test of the installed copy:
      Results: 26 passed, 1 failed

## Done when (automated)

- [x] `bash docs/tests/test-tests-use-src.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/tasks/review/991-tests-exercise-src-the-code-being-built-not-the-in.md

## Grounding

**Touching:** docs/tests/test-release-tag.sh
**Sources:** `docs/tests/` (the test suite), `docs/guides/running-tests.md` (how tests run and read src/)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-16 · fix pass round 4 of plan 78: `bash docs/tests/test-tests-use-src.sh` exited 1, and again on its rerun alone:

```
        FAIL: these test lines load the installed copy; use $SB_SRC (lib-src.sh) or mark a test of the installed copy:
      Results: 26 passed, 1 failed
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
- 2026-12-16 · fix pass round 5 of plan 78: `bash docs/tests/test-tests-use-src.sh` failed: expected every test reads `$SB_SRC`, got FAIL names `docs/tests/test-release-tag.sh:237` as loading the installed copy. again:

      expected: every test reads `$SB_SRC`
      actual: FAIL names `docs/tests/test-release-tag.sh:237` as loading the installed copy.
      found by the breaker on #1009

The breaker's probe:

```
bash docs/tests/test-tests-use-src.sh   # Results: 26 passed, 1 failed
  FAIL: these test lines load the installed copy; use $SB_SRC (lib-src.sh) or mark a test of the installed copy:
      docs/tests/test-release-tag.sh:237: check "unreleased src/ on main: names the edited file" "$(grep -c '^    sprint.sh$' <<<"$OUT")" "1"
```


## Questions

**Status: READY**

## Completed

**Summary**: The release-tag test now matches the `    sprint.sh` output line with `grep -cx` rather than an anchored regex. The anchored regex's `$` made the src/ guard treat a quoted output pattern as a path into the installed copy.

**Checks run**: `bash docs/tests/test-tests-use-src.sh` (27 passed, 0 failed); `bash docs/tests/test-release-tag.sh` (75 passed, 0 failed).

- [x] `bash docs/tests/test-tests-use-src.sh` passes.

### Files changed
docs/tests/test-release-tag.sh

### Decided
- Decided: fix the test line instead of the guard, because the line greps release.sh output for the text `    sprint.sh` and loads nothing. `grep -cx` matches that same whole line, and it leaves the guard's rule unchanged: a `$` inside a quoted string counts as code.

### Edges found
- guard false positive: a single-quoted grep pattern with a `$` anchor that names a shipped file (`'^    sprint.sh$'`), in a test that cds to the repo root, reads to the guard as loading the installed copy. Writing the pattern as an unanchored phrase (`grep -x`) avoids it.

### Rules checked
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-release-tag.sh:237: `grep -cx '    sprint.sh'` gives 0 on output with no file line, `    src/sprint.sh`, or a trailing space, and 2 on a repeated line)
- A script reads the installed copy only when marked (running-tests.md) — pass (docs/tests/test-release-tag.sh:237 no longer flagged; `bash docs/tests/test-tests-use-src.sh` 27 passed)
- Test sets up what it needs, no network — pass (docs/tests/test-release-tag.sh:237 reads the stubbed release.sh output in `$OUT`)

**Breaker**: 9 cases tried · 0 fixed · 0 filed · $0.39

**Proof**: 2026-12-16 · bash docs/tests/test-tests-use-src.sh · pass

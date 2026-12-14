# Task 933: Fix plan 71: bash docs/tests/test-no-stale-refs.sh fails

**Feature**: none
**Created**: 2026-12-13
**Plan**: 71
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-proof.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-no-stale-refs.sh` exited 1 in the full suite. Fix what it reports: the code when the code is wrong, the test when the test is wrong. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: blocked/ outside a migration line (task states: backlog, next, doing, review, done):
        FAIL: no "landed" on what people read (say "in review")
        ▸ script FAIL (test-no-stale-refs.sh) exit=1 · 6s

## Done when (automated)

- [x] `bash docs/tests/test-no-stale-refs.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/71-plan-start-builds-an-efficient-plan-and-tests-it-o.md

## Grounding

**Touching:** docs/sprintbias/scripts/signoff-lib.sh
**Sources:** `docs/sprintbias/scripts/signoff-lib.sh` (fix-pass task lookup and the final-check task text), `docs/tests/test-no-stale-refs.sh` (shipped-surface vocabulary)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-13 · fix pass round 1 of plan 71: `bash docs/tests/test-no-stale-refs.sh` exited 1 in the full suite:

```
        FAIL: blocked/ outside a migration line (task states: backlog, next, doing, review, done):
        FAIL: no "landed" on what people read (say "in review")
        ▸ script FAIL (test-no-stale-refs.sh) exit=1 · 6s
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
- 2026-12-13 · bug report docs/bugs/27-failing-test-bash-docs-tests-test-no-stale-refs-sh.md closes when this lands

## Questions

**Status: READY**

## Completed

**Summary**: The fix-pass lookups in signoff-lib.sh no longer scan the retired blocked/ folder, and the final-check task text says "in review" in place of "landed".

### Files changed
docs/sprintbias/scripts/signoff-lib.sh
docs/tests/test-no-stale-refs.sh
docs/tests/test-proof.sh

### Decided
- Decided: fix the code, not the test, because blocked/ is a retired state (validate --fix migrates it to backlog/) and the test's vocabulary rule matches the manual.

### Edges found
- stale-vocabulary: new code in signoff-lib.sh reintroduced blocked/ globs and the word "landed" on generated task text.
- stale-vocabulary (breaker): `proof` printed "✓ Bug report closed: … (fix #N landed)"; the test's identifier strip (`landed)`) hid it. Message now reads "(fixed by #N)" (signoff-lib.sh:383, test-proof.sh:525), and the strip drops `landed)` only as a case label opening the line (test-no-stale-refs.sh:433), so a printed "landed)" fails the scan (checked by restoring the old string: FAIL names signoff-lib.sh:383).

Checks run: `bash -n docs/sprintbias/scripts/signoff-lib.sh`; `bash docs/tests/test-no-stale-refs.sh` → 37 passed, 0 failed (guards the shipped surface against retired states and words).

### Rules checked
- Each check fails when the behavior it proves breaks — fail, fixed (docs/tests/test-no-stale-refs.sh:433: the `landed)` strip let a printed string pass)
- Each test case names the failure it guards — pass (docs/tests/test-no-stale-refs.sh:428)
- Fix each bug in the code this task changed — pass (docs/sprintbias/scripts/signoff-lib.sh:383)
- Done when met and **Proof**: passed — pass (bash docs/tests/test-no-stale-refs.sh → 37 passed, 0 failed)

**Breaker**: 5 cases tried · 1 fixed · 0 filed — targeted test green; blocked/ scan over signoff-lib.sh clean; every non-comment `landed` in shipped code (3 hits once the `)` strip is lifted: two case labels and one printed message) — the message was a real hit; reverting the message makes the test fail; test-proof.sh (199 passed) and test-commands.sh green. · $0.58

**Proof**: 2026-12-13 · bash docs/tests/test-no-stale-refs.sh && bash docs/tests/test-proof.sh · pass

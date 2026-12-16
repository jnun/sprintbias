# Task 994: Fix #965: bash docs/tests/test-policy.sh fails

**Feature**: none
**Created**: 2026-12-15
**Plan**: 76
**From plan**: none
**Depends on**: none
**Size**: small
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #965
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh, bash docs/tests/test-validate-tasks.sh, bash docs/tests/test-work-landing-test-runs.sh, bash docs/tests/test-work-plan-close.sh
**Refined**: 0
**Reworked**: 0

## Problem

`bash docs/tests/test-policy.sh` failed: expected lib.sh comment blocks are 1-3 line contracts, got lib.sh:1453 (8 lines, `sprintbias_suite_parts`), lib.sh:1581 (5), lib.sh:3439 (4) fail the check (lib.sh is not in this task's files). Add a case for this failure to it, then fix what it reports: the code when the code is wrong, the test when the test is wrong. It is filed on #965 because the failure names files it changed. Its failure lines:

      expected: lib.sh comment blocks are 1-3 line contracts
      actual: lib.sh:1453 (8 lines, `sprintbias_suite_parts`), lib.sh:1581 (5), lib.sh:3439 (4) fail the check (lib.sh is not in this task's files)
      found by the breaker on #971

The breaker's probe:

```
bash docs/tests/test-policy.sh 2>&1 | grep -A3 'FAIL:'
```

## Done when (automated)

Delivers plan 76's Goal: the suite-part count (#965) and the test-task hold (#976) land with lib.sh's comments kept as 1-3 line contracts, so the plan's test task runs a green policy check.

- [x] The three comment blocks above `sprintbias_suite_parts` (#965), `sprintbias_suite_only` (#965) and `sprintbias_plan_test_waits` (#976) in `docs/sprintbias/lib.sh` each read as a 1-3 line contract; detail the code already shows leaves the comment. `bash docs/tests/test-policy.sh`
- [x] The check's own fixture (`comments.sh` in test-policy.sh: a 4-line header passes, a 4-line block past it fails, named file:line) still passes, so a long block added later fails the same way. `bash docs/tests/test-policy.sh`
- [x] The suite-part and test-task behavior is unchanged: comments only. `bash docs/tests/test-validate-tasks.sh`, `bash docs/tests/test-work-landing-test-runs.sh`, `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: fix the code, not the test, because the 1-3 line contract is the policy and test-policy.sh already holds a fixture for this failure; a new case would repeat it.
- Decided: no **Depends on**, because #965 and #976 have done their work (review/); #968 (doing/) shares lib.sh but builds nothing this task needs, and work holds the two apart on the shared file.

## Grounding

**Touching:** docs/sprintbias/lib.sh
**Uses:** docs/tests/test-policy.sh

**Sources:** `docs/sprintbias/lib.sh` (shared helpers, per `docs/project.md` **Patterns**), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `docs/tests/test-policy.sh` → "Comment contracts" (`comment_runs`: past the file header, a comment run is 1-3 lines)
**Terms:**
- None.
**Conflicts:**
- The `sprintbias_suite_parts` block also documents `sprintbias_suite_parts_v` on its 9th line → keep a 1-3 line contract for each function; the `_v` line may stay as its own short block above `_sb_parts_for` so neither run reaches 4 lines.

## References

docs/tasks/review/976-a-plan-s-test-task-runs-only-after-every-other-mem.md (`sprintbias_plan_test_waits`)
docs/tests/test-policy.sh (`comment_runs`, "Comment contracts")
docs/tasks/review/965-a-tests-entry-that-names-a-script-the-full-suite-r.md

## Test log

- 2026-12-15 · fix pass round 1 of plan 76: `bash docs/tests/test-policy.sh` failed: expected lib.sh comment blocks are 1-3 line contracts, got lib.sh:1453 (8 lines, `sprintbias_suite_parts`), lib.sh:1581 (5), lib.sh:3439 (4) fail the check (lib.sh is not in this task's files):

````
      expected: lib.sh comment blocks are 1-3 line contracts
      actual: lib.sh:1453 (8 lines, `sprintbias_suite_parts`), lib.sh:1581 (5), lib.sh:3439 (4) fail the check (lib.sh is not in this task's files)
      found by the breaker on #971

The breaker's probe:

```
bash docs/tests/test-policy.sh 2>&1 | grep -A3 'FAIL:'
```
````

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `bash docs/tests/test-policy.sh` still fails "Comment contracts" on lib.sh:1453 (8 lines, above `sprintbias_suite_parts_v`/`sprintbias_suite_parts`), lib.sh:1581 (5, `sprintbias_suite_only`), lib.sh:3439 (4, `sprintbias_plan_test_waits`).
- The fixture case ("comment runs: a header and a 3-line block pass") passes; the check itself is sound.
- #965 and #976 sit in review/, so the code under these comments is landed; only the comments need trimming.

### Remaining work
- Cut each of the three blocks in `docs/sprintbias/lib.sh` to a 1-3 line contract (signature -> output, plus the one fact a caller needs); drop detail the code shows.
- Keep the `sprintbias_suite_parts_v` note as its own block of 1-3 lines.
- Run `bash docs/tests/test-policy.sh`, `bash docs/tests/test-validate-tasks.sh`, `bash docs/tests/test-work-landing-test-runs.sh`, `bash docs/tests/test-work-plan-close.sh` green.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The three long comment blocks in lib.sh (above `sprintbias_suite_parts`, `sprintbias_suite_only`, `sprintbias_plan_test_waits`) now read as 1-3 line contracts, so the policy check's "Comment contracts" case passes; no code changed.

### Decided
- Decided: the `sprintbias_suite_parts_v` line stays as its own 1-line contract above the cache variables, and the `sprintbias_suite_parts` contract moves to sit directly above its function, because each function then carries its own contract and neither run reaches 4 lines.
- Decided: the parser detail (line continuations, comments, here-documents, quoted strings, arrays name nothing) leaves the comment, because the Python parser in the function body shows it.

### Edges found
- test speed: `bash docs/tests/test-policy.sh` plus the three behavior scripts take over 10 minutes run in one chained command; run each on its own.

### Checks
Ran one script at a time: test-policy.sh 367 passed; test-validate-tasks.sh 250; test-work-landing-test-runs.sh 34; test-work-plan-close.sh 180; 0 failed each.
- [x] Three comment blocks are 1-3 line contracts. `bash docs/tests/test-policy.sh`
- [x] The `comments.sh` fixture cases still pass. `bash docs/tests/test-policy.sh`
- [x] Behavior unchanged (comments only, `bash -n` clean). `bash docs/tests/test-validate-tasks.sh`, `bash docs/tests/test-work-landing-test-runs.sh`, `bash docs/tests/test-work-plan-close.sh`

### Files changed
- docs/sprintbias/lib.sh

### Rules checked
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-policy.sh:113; a 4-line block put into a copy of lib.sh at 1460 is named `lib4.sh:1460 4`)
- Run the task's **Tests** until they pass — pass (docs/tests/test-policy.sh:114; 367, 250, 34, 180 passed, 0 failed)
- Done when met and **Proof**: passed — pass (docs/sprintbias/lib.sh:1453, :1465, :1577, :3433; each block 1-3 lines)
- Each Decided: line holds up — pass (docs/sprintbias/lib.sh:1453; the `_v` contract sits above its own cache, `sprintbias_suite_parts`' above its function)

**Breaker**: 10 cases tried · 0 fixed · 0 filed (`bash -n` on lib.sh; test-policy.sh run twice; a 4-line block in a lib.sh copy fails the check, named; `sprintbias_suite_parts` with `npm test`, a missing script, an empty command and `run-all.sh` (globs, names none) each list nothing, as the comment says; `sprintbias_suite_parts_v` twice keeps its cache, then a new command resets it; a plan member with no task file still waits, as the `sprintbias_plan_test_waits` comment says; the three behavior scripts green) · $0.49

**Proof**: 2026-12-15 · bash docs/tests/test-policy.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-work-landing-test-runs.sh; bash docs/tests/test-work-plan-close.sh · pass

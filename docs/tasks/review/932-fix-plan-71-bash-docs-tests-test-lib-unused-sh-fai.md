# Task 932: Fix plan 71: bash docs/tests/test-lib-unused.sh fails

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
**Tests**: bash docs/tests/test-lib-unused.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-lib-unused.sh` exited 1 in the full suite. Fix what it reports: the code when the code is wrong, the test when the test is wrong. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: lib.sh functions and config keys all have a shipped reader
        ▸ script FAIL (test-lib-unused.sh) exit=1 · 1s

## Done when (automated)

- [x] `bash docs/tests/test-lib-unused.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/71-plan-start-builds-an-efficient-plan-and-tests-it-o.md

## Grounding

**Touching:** docs/sprintbias/lib.sh
**Sources:** `docs/sprintbias/lib.sh` (shared shell library), `docs/tests/test-lib-unused.sh` (dead-weight guard)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-13 · fix pass round 1 of plan 71: `bash docs/tests/test-lib-unused.sh` exited 1 in the full suite:

```
        FAIL: lib.sh functions and config keys all have a shipped reader
        ▸ script FAIL (test-lib-unused.sh) exit=1 · 1s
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
- 2026-12-13 · bug report docs/bugs/26-failing-test-bash-docs-tests-test-lib-unused-sh-pl.md closes when this lands

## Questions

**Status: READY**

## Completed

**Summary**: Deleted three lib.sh functions left with no caller when polish was retired (`sprintbias_suite_source` and its two subshell wrappers), so the dead-weight guard passes.

Checks run: `bash docs/tests/test-lib-unused.sh` (19 passed, 0 failed), `bash -n docs/sprintbias/lib.sh`, `bash docs/tests/test-commands.sh` (all surfaced).

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/guides/test.md
docs/tests/test-no-stale-refs.sh
CHANGELOG.md

### Decided
- Decided: fix the code, not the test, because the test is right: `sprintbias_suite_source` lost its only caller when `polish-lib.sh` was deleted, and `_sb_conf_suite_cmd` / `sprintbias_map_command` were subshell wrappers only it used; every live caller uses the `_v` forms.
- Decided: fold the deleted wrappers' descriptions into the `_v` functions' comments, because those comments pointed at the removed names.

### Edges found
- dead code: a function retired with its last caller (polish) stayed behind in lib.sh after it was moved there from polish-lib.sh.
- neighbors (breaker): shipped `docs/sprintbias/guides/test.md:12` sent readers to `./sprint.sh help polish`, which prints "No command matches 'polish'" since #911; now `help work`, locked by a `help polish` check in `docs/tests/test-no-stale-refs.sh`.

### Rules checked
- Prove each Done when with the fewest, fastest checks — pass (docs/tests/test-lib-unused.sh:263)
- Each check fails when the behavior breaks — pass (docs/tests/test-lib-unused.sh:246; fixture cases flag an unused function and key, exit 1)
- Run a neighbor test only when it answers a question about changed code — pass (test-policy, test-proof, test-validate-tasks, test-proof-route all green on the `_v` callers)
- Each Decided: line holds up — pass (docs/sprintbias/lib.sh:456; no caller of the three removed names left in docs/, sprint.sh, setup.sh or the manuals)
- Shipped files carry no dev-only text (grep for release.sh, src/, CONTRIBUTING, "this repo") — pass (docs/sprintbias/guides/test.md:12)
- Each test names the real failure it guards — pass (docs/tests/test-no-stale-refs.sh:388)

**Breaker**: 10 cases tried · 1 fixed · 0 filed — grepped the three removed names across shipped and dev files (no caller), `bash -n lib.sh`, ran the guard twice, called `sprintbias_suite_cmd`, `sprintbias_map_command_v "Test one"`, `sprintbias_is_suite` bare and with a filter argument, and ran test-commands, test-policy, test-proof, test-validate-tasks, test-proof-route; then followed the shipped test guide's own pointer `./sprint.sh help polish` (dead since polish retired; fixed to `help work`, new stale-ref check fails on the old line and passes now). · $0.63

**Proof**: 2026-12-13 · bash docs/tests/test-lib-unused.sh && bash docs/tests/test-no-stale-refs.sh · pass

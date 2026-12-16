# Task 944: Fix plan 72: bash docs/tests/test-person-only.sh is flaky

**Feature**: none
**Created**: 2026-12-13
**Plan**: 72
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-person-only.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-person-only.sh` failed, then passed on its rerun (flaky: failed in the full suite, then passed alone). A test that fails only sometimes hides real failures and trains everyone to ignore a red run. Find what makes it flaky (timing, order, shared state) and fix it, or delete it when another test proves the same behavior. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: plan start re-run: an Owner: human member stays and is named (missing: yours (**Owner**: human), stays in backlog/: #81)
        FAIL: plan start names each person-only step up front (missing: You need to do #81 App store before plan 8 can close → ./sprint.sh ship --accept 81)
        FAIL: …one line each (missing: You need to do #82 App store copy before plan 8 can close → ./sprint.sh ship --accept 82)
        ▸ script FAIL (test-person-only.sh) exit=1 · 92s · 26s CPU

## Done when (automated)

- [x] `bash docs/tests/test-person-only.sh` passes on every run, or it is deleted and the test that proves the same behavior is named here.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/72-docs-in-step-the-philosophy-shipped-and-a-suite-yo.md

## Grounding

**Touching:** docs/tests/test-person-only.sh
**Sources:** `docs/guides/running-tests.md` (the test ladder and how the suite runs)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases: a sandboxed test runs real scripts against a stub CLI, no live AI.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-13 · fix pass round 2 of plan 72: `bash docs/tests/test-person-only.sh` flaky: failed in the full suite, then passed alone:

```
        FAIL: plan start re-run: an Owner: human member stays and is named (missing: yours (**Owner**: human), stays in backlog/: #81)
        FAIL: plan start names each person-only step up front (missing: You need to do #81 App store before plan 8 can close → ./sprint.sh ship --accept 81)
        FAIL: …one line each (missing: You need to do #82 App store copy before plan 8 can close → ./sprint.sh ship --accept 82)
        ▸ script FAIL (test-person-only.sh) exit=1 · 92s · 26s CPU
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
- 2026-12-13 · bug report docs/bugs/30-flaky-test-bash-docs-tests-test-person-only-sh-pla.md closes when this lands

## Questions

**Status: READY**

## Completed

**Summary**: The re-run of `plan start 8` in test-person-only.sh now goes through the stub CLI and a clean env like every other AI step in the test, so it never calls the real AI.

Cause: line 267 ran `plan.sh start 8` a second time with no `SPRINTBIAS_CLI` stub and the caller's env. Plan start's organize pass is an AI step; inside an agent session the mode resolved to emit (prints the prompt, fast, passes), but in the full suite outside one it resolved to exec and handed the organize prompt to the real `claude` (92s). A live session that returned ORGANIZED left #80 with no targeted check, so plan start stopped at "Organize check failed … Nothing moved", before the "yours (**Owner**: human)" and "You need to do" lines: exactly the three missing lines.

Checks run:
- Before the fix, with CLAUDECODE/AI_AGENT unset and a fake `claude` on PATH that logs each call: the test called it with "You organize plan 8 …" (the leak, reproduced).
- After the fix, the same env: 115 passed, 0 failed, no call logged; in the agent env: 115 passed, 0 failed.
- `bash docs/tests/test-person-only.sh`: 115 passed, 0 failed.

### Files changed
docs/tests/test-person-only.sh

### Decided
- Decided: route the re-run through `env_clean` and the stub rather than delete it, because its three checks (the re-run names an Owner: human member, the "You need to do" lines) have no other test, and the stub makes it deterministic and offline.

### Edges found
- Environment: a test step that runs an AI-capable script without `SPRINTBIAS_CLI`/`SPRINTBIAS_MODE` passes inside an agent session (emit) and calls the live CLI outside one (exec). Other `plan start` calls in docs/tests use `--commit-only` or the stub.

### Rules checked
- Each test sets up its own stubs, runs without live keys or network (test.md) — pass (docs/tests/test-person-only.sh:269)
- AI steps use a stub CLI or emit mode, no network in tiers 0-2 (running-tests.md) — pass (docs/tests/test-person-only.sh:269)

**Breaker**: 7 cases tried · 0 fixed · 0 filed · $0.39

**Proof**: 2026-12-13 · bash docs/tests/test-person-only.sh · pass

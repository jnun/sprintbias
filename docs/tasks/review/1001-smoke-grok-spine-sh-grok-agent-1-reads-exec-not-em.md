# Task 1001: smoke-grok-spine.sh: GROK_AGENT=1 reads exec, not emit

**Feature**: none
**Created**: 2026-12-15
**Plan**: none
**From plan**: 78
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/smoke-grok-spine.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/smoke-grok-spine.sh` fails one case, "GROK_AGENT=1 → emit": `sprintbias_ai_mode` with `SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build GROK_AGENT=1` prints `exec`. The same failure shows on the last committed copy of the smoke (before #991 moved it to `src/`), so it predates plan 78. Either the agent-session detection lost `GROK_AGENT`, or the smoke's expectation is stale (an exported `SPRINTBIAS_MODE` or the #852 exec rule may now win).


## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names, in backticks,
     the targeted test that proves it: the test file, class or case, with its
     filter arguments (`bash docs/tests/test-login.sh`,
     `docs/tests/ios_test.sh --only RetryAfterTests`). The whole-codebase
     suite runs on its own, outside the task (the platform suite, and before
     a release). An example stands for its class (other formats, re-runs,
     empty input). -->

- [x] `sprintbias_ai_mode` under `GROK_AGENT=1` gives the mode the manual and `provider-reality.md` name for a Grok agent session, and the smoke asserts that mode. `bash docs/tests/smoke-grok-spine.sh`

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

None. The scripts prove it.

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

<!-- sb:hint  Related docs or files, one path per line. -->

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

**Summary**: The smoke's agent-detection case now clears `SPRINTBIAS_MODE` and runs in its scratch box, so it reads auto-detect (`GROK_AGENT=1` → emit) instead of the caller's explicit mode.

### Files changed
docs/tests/smoke-grok-spine.sh

### Decided
- Decided: the code is right and the smoke was wrong. `sprintbias_ai_mode` still lists `GROK_AGENT` among `SPRINTBIAS_AGENT_MARKERS` (since 10cc7a2, #852, which only moved the markers into one list) and returns emit for it; provider-reality KK-03 names that, and KK-04 says an explicit `SPRINTBIAS_MODE` or config `MODE` wins over auto-detect. The case failed only when the smoke ran with `SPRINTBIAS_MODE=exec` exported, as a work run's tests do.
- Decided: the clean-env exec case clears `SPRINTBIAS_MODE` the same way, so it holds under any caller.

### Tests
- `bash docs/tests/smoke-grok-spine.sh`: 25 passed, 0 failed, 1 skipped (grok not on PATH), under bash and /bin/bash with `SPRINTBIAS_MODE` unset, `exec` and `emit`; before the fix it failed 1 with `SPRINTBIAS_MODE=exec`.

**Proof**: 2026-12-16 · bash docs/tests/smoke-grok-spine.sh · pass

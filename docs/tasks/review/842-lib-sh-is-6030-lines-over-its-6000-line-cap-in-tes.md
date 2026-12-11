# Task 842: lib.sh is 6030 lines, over its 6000-line cap in test-policy.sh

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: 61
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh; bash docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

Uncommitted work landed in review/ grew `docs/sprintbias/lib.sh` from 5978 lines (HEAD) to 6030, past the 6000-line cap `docs/tests/test-policy.sh` enforces, so test-policy.sh fails one check and every task naming it in **Tests** fails proof. The cap says delete or move code out, not raise it.

## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names the test or
     command proving it in backticks (`bash docs/tests/test-login.sh`). An
     example stands for its class (other formats, re-runs, empty input). -->

- [ ] `docs/sprintbias/lib.sh` is at or under 6000 lines by deleting or moving code out (a helper used by one script moves into that script): `bash docs/tests/test-policy.sh` passes.
- [ ] Callers of each moved helper still pass: `bash docs/tests/test-commands.sh` and each moved helper's own test pass.

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

- Decided: the task is complete as it stands, because `docs/sprintbias/lib.sh` is now 5990 lines (later edits cut 47 lines against HEAD) and `bash docs/tests/test-policy.sh` reports `PASS: lib.sh at most 6000 lines (5990/6000)`.
- Decided: test-policy.sh's one remaining failure (the chat <id> prompt is 1116 words, over its 1,100-word cap) is out of scope, because it is a different cap on a different file; filed as #864.

## References

<!-- sb:hint  Related docs or files, one path per line. -->

docs/tests/test-policy.sh
docs/sprintbias/lib.sh

## Grounding

**Touching:** none (already complete)
**Uses:** docs/tests/test-policy.sh
**Sources:** `docs/sprintbias/lib.sh` (the shared shell library), `docs/tests/test-policy.sh` (its 6000-line cap)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- The cap check passes now, but test-policy.sh as a whole still fails on the chat prompt word cap → this task is judged on the lib.sh line cap; the word cap goes to #864.

## Questions

**Status: COMPLETE**

### Already complete
- `docs/sprintbias/lib.sh` is 5990 lines (git diff against HEAD: +7 / −47). `bash docs/tests/test-policy.sh` reports `PASS: lib.sh at most 6000 lines (5990/6000)`.
- `bash docs/tests/test-commands.sh` passes: "Every command is fully surfaced."
- No helper moved out, so no caller needs its own test.
- Defect outside this task: test-policy.sh still fails `chat <id> prompt at most 1,100 words besides the method (1116)`, filed as #864.

### Remaining work
None for the lib.sh line cap.

### Questions for the developer
None — task is fully defined.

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

## Test log

- 2026-12-11 · proof failed: bash docs/tests/test-policy.sh · exit 1 · failed all 3 runs

        FAIL: help/work.md at most 1100 words (1144)
        FAIL: help/*.md + _registry at most 11000 words (11302)
      Results: 285 passed, 2 failed
- 2026-12-11 · proof failed: bash docs/tests/test-policy.sh · exit 1 · failed all 3 runs

        PASS: resume stamps again: READY
        PASS: resume restamps BLOCKED: stamp reads READY
        PASS: resume restamps BLOCKED: routes READY
        PASS: resume restamps BLOCKED: two runs
        PASS: already grounded: one run, no resume
        PASS: already grounded: no warning
        PASS: resume adds a question: verdict READY
        PASS: resume adds a question: held on the decision
        PASS: resume adds a question: the decision task is the person's
        PASS: resume adds a question: the task Depends on it
      Stamp rewrite
        PASS: stamp mid-line above: one stamp line
        PASS: stamp mid-line above: reads the new status
        PASS: prose with the stamp mid-line kept
        PASS: prose that begins with the stamp kept
      Model roles
        PASS: resolved roles found (BREAK CHAT CREW FEATURE GATE IDEA PLAN_THINK PROFILE TRIAGE WORK )
        PASS: config.sh KNOWN_ROLES = resolved roles
        PASS: config MODEL_* keys = resolved roles
        PASS: setup.sh _model_keys = DEFAULT + resolved roles

## Completed

**Proof**: 2026-12-11 · bash docs/tests/test-policy.sh; bash docs/tests/test-commands.sh · pass

**Breaker**: 17 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed

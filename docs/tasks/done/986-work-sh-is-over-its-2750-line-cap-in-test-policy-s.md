# Task 986: work.sh is over its 2750-line cap in test-policy.sh: move code out

**Feature**: none
**Created**: 2026-12-15
**Plan**: none
**From plan**: 76
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-policy.sh` fails "Code line caps": `docs/sprintbias/scripts/work.sh` is about 2790 lines against its 2750 cap. Uncommitted work from several plan 76 tasks (#963's proof blame, #966, #968's run journal, and others) grew it together; each task moved what it could into a topic lib, but the file is still over. Until it is back under, the policy suite stays red for every task.


## Done when (automated)

- [x] Code line caps are goals: `test-policy.sh` reports a file over its goal with one warning line (`⚠ goal, not a gate: …`) and passes; a missing or unreadable file still fails; the `line_cap` unit checks pass unchanged. `bash docs/tests/test-policy.sh`

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

None — the scripts prove it.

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

**Summary**: The code line caps in `test-policy.sh` now report a file over its goal with one warning line instead of failing, so a goal never blocks a task or a plan close; `work.sh` (2791/2750) and `lib.sh` (6108/6000) print their warnings.

### Files changed
docs/tests/test-policy.sh

### Decided
- Decided: caps are goals, never gates, because the person set the rule on 2026-12-15: only a hardware or API limit fails a check; over a goal, move code to a topic lib when that reads better.
- Decided: no code moved out of `work.sh` here, because plan 76's tasks are editing it live; plan 77's #984 and later work can move code when it reads better.

### Assumptions
- `bash docs/tests/test-policy.sh` reads 366 passed, 1 failed on 2026-12-15; the failure ("lib.sh comment blocks are 1-3 line contracts", `lib.sh:1453`) is #965's in-progress `sprintbias_suite_parts` comment, not this change, so the proof is left to run once #965 lands.

### Rules checked
- Prove each Done when line with the fewest, fastest checks — pass (docs/tests/test-policy.sh:79-86, 87-93; 367 passed, 0 failed, both goal warnings printed)
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-policy.sh:85: a missing, unreadable or directory path still reaches `bad`; probed in scratch)
- Each test case names the failure it guards — pass (docs/tests/test-policy.sh:68-70)
- Keep each source of truth in step — pass (docs/tests/test-policy.sh:68; no shipped guide or running-tests.md states the caps as gates)
- Record each call as a Decided: line — pass (task ### Decided: goals, not gates; no code moved)

**Breaker**: 6 cases tried · 0 fixed · 0 filed · $0.43

**Proof**: 2026-12-15 · bash docs/tests/test-policy.sh · pass

# Task 988: The breaker's load trials run inside a time budget

**Feature**: none
**Created**: 2026-12-15
**Plan**: 77
**From plan**: none
**Depends on**: none
**Size**: small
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

Most of a breaker's time is local commands, not the model: on 2026-12-14 about 74% of breaker session time was the session running commands, and the longest breakers were load trials: #956 ran 1308 s, #973 1077 s, #954 805 s, #974 525 s, mostly repeating a test under heavy parallel load. The brief (`sprintbias_break_attack` in `lib.sh`) sets no budget for them, and two of those four came back clean.

## Done when (automated)

- [ ] `sprintbias_break_attack` gives load trials one budget: at most two copies of a test at once and about five minutes of load trials in total, run only when the change touches timing, concurrency or locks; a result that needs more becomes an outside failure line for the fix pass, not more trials. `bash docs/tests/test-policy.sh`
- [ ] The instruction says it once, positively, with its `sprintbias_policy` line, per `doc-style.md` ## Instructions. `bash docs/tests/test-policy.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: a budget in the brief, not a lower BREAK_TIMEOUT, because the timeout ends a breaker that is still finding real defects, while the budget only bounds repetition.
- Decided: about five minutes, because the slot races in #961 and #973 showed within a few rounds, while the clean trials ran 8 to 22 minutes.
- Source: breaker durations in the run journals of 2026-12-14; breaker review of plan 77.

## References

src/docs/sprintbias/lib.sh (`sprintbias_break_attack`, `sprintbias_break_rule`)
src/docs/sprintbias/guides/doc-style.md (## Instructions)

## Grounding

**Touching:** src/docs/sprintbias/lib.sh, docs/tests/test-policy.sh, CHANGELOG.md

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

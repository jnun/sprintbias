# Task 979: A change that touches only test files gets a short breaker brief: does the test still catch what it guards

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

The breaker gets one brief for every change (`sprintbias_break_rule` in `lib.sh`). On 2026-12-14 nine breakers ran on changes that touched only test files (#937, #942, #951, #954 to #957, #972, #974): four found real defects (vacuous guards in #937 and #956, a copied constant in #951, a hang in #972) and five came back clean after 27 minutes, most of it load trials on a widened bound. A test that cannot fail is the defect worth finding in a test-only change; a long load trial is not.

## Done when (automated)

- [ ] When the task's Files step passed and every path in its ### Files changed is a test script under the project's test roots (`sprintbias_test_roots`), not the suite runner (`TEST_SUITE`'s script) and not a shared test library (`lib-*.sh`), `sprintbias_break_rule` gives the short brief: show the changed test still fails on the defect it guards, by breaking that code in a copy of the tree under `$SPRINTBIAS_SCRATCH` and running the test there, never editing tracked files; then run it three times, one beside a second copy. `bash docs/tests/test-policy.sh`
- [ ] Any other change, or a Files step that did not pass, gives today's full brief. `bash docs/tests/test-policy.sh`
- [ ] The short brief carries the same `sprintbias_policy` line, JSON result and ### Rules checked contract, so routing is unchanged. `bash docs/tests/test-policy.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: shorten the brief, never skip the breaker, because four of nine test-only breakers found a real defect.
- Decided: mutations happen in a copied tree, because the checkout is shared with running proofs, and an edited tracked file fails other tasks.
- Decided: the suite runner and shared test libraries keep the full brief, because a change there changes every script that uses them.
- Source: breaker results in the run journals of 2026-12-14; breaker review of plan 77.

## References

src/docs/sprintbias/lib.sh (`sprintbias_break_rule`, `sprintbias_break_attack`, `sprintbias_test_roots`)
src/docs/sprintbias/guides/audit.md, src/docs/sprintbias/guides/test.md (## Proving work)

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

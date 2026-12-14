# Task 943: Fix plan 72: bash -c 'grep -n "\ fails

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
**Tests**: bash -c 'grep -n "\
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash -c 'grep -n "\` failed: expected no output (polish is retired, #911), got CLAUDE.md:20 lists `polish` among the interface words in Guiding principles 3 (CLAUDE.md is gitignored, so test-no-stale-refs.sh never scans it).. Fix what it reports: the code when the code is wrong, the test when the test is wrong. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

      expected: no output (polish is retired, #911)
      actual: CLAUDE.md:20 lists `polish` among the interface words in Guiding principles 3 (CLAUDE.md is gitignored, so test-no-stale-refs.sh never scans it).
      found by the breaker on #928

## Done when (automated)

- [ ] `bash -c 'grep -n "\` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/72-docs-in-step-the-philosophy-shipped-and-a-suite-yo.md

## Test log

- 2026-12-13 · fix pass round 1 of plan 72: `bash -c 'grep -n "\` failed: expected no output (polish is retired, #911), got CLAUDE.md:20 lists `polish` among the interface words in Guiding principles 3 (CLAUDE.md is gitignored, so test-no-stale-refs.sh never scans it).:

```
      expected: no output (polish is retired, #911)
      actual: CLAUDE.md:20 lists `polish` among the interface words in Guiding principles 3 (CLAUDE.md is gitignored, so test-no-stale-refs.sh never scans it).
      found by the breaker on #928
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
- 2026-12-13 · bug report docs/bugs/29-failing-test-bash-c-grep-n-plan-72.md closes when this lands

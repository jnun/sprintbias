# Task 892: Fix plan 66: full suite fails after polish

**Feature**: none
**Created**: 2026-12-11
**Plan**: 66
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

Plan 66's full suite failed at sign-off on 2026-12-11. The failure matched no
member's files, so it may predate the plan. The failing output is under
## Test log. Fix it in this task; the plan signs off once the suite is green.

## Done when (automated)

- [ ] Add a test that fails on this, then make it pass: Full suite `bash docs/tests/run-all.sh` fails after polish: >       Failed: >         - test-policy.sh >             FAIL: help/work.md at most 1100 words (1... (`bash docs/tests/test-policy.sh`)
- [ ] The failing tests pass: `bash docs/tests/test-policy.sh`

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/66-the-harness-manages-scratch-work.md

## Test log

- 2026-12-11 · full suite failed at plan 66 sign-off (no member matched):

```
Full suite `bash docs/tests/run-all.sh` fails after polish:
>       Failed:
>         - test-policy.sh
>             FAIL: help/work.md at most 1100 words (1110)
>             rerun: bash docs/tests/test-policy.sh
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

## Completed

**Summary**: help/work.md trimmed to its 1100-word cap (three wordy phrases shortened, every rule kept); test-work-forks, test-files-only, test-proof and test-edge-cases-signoff already pass after polish's repairs (the forks failure was load in the full run).

### Decided
- Decided: fixed help/work.md's landing-steps sentence now gives one repair round to Files and New files only, reflowed to the page's line width, still 1100 words, because the trim's "each with one repair round" also covered Proof, which has no repair round in work.sh

- Decided: shorten wording rather than raise the cap, because the caps keep context cost down.
- Decided: help/work.md's landing-steps sentence gives one repair round to Files and New files only, because the trim's "each with one repair round" also covered Proof, which has none (polish).

### Files changed

- docs/sprintbias/help/work.md

**Proof**: 2026-12-11 · bash docs/tests/test-policy.sh · pass

**Breaker**: 7 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed

# Task 937: The full suite runs fewer whole stubbed work runs and finishes in under 5 minutes

**Feature**: none
**Created**: 2026-12-13
**Plan**: none
**From plan**: none
**Depends on**: 931
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-run-all-summary.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

Plan close and release wait on the full suite, and the suite is slow. About 11
scripts over 60 s each start a whole stubbed `work` run to check one behavior.
Six tuning passes (#860, #878, #881, #882, #883, #884) split scripts and cut
waits, and none held, because each script still pays for a full run. #931
records each script's CPU seconds. This task uses those numbers to test each
behavior through the smallest piece of code that proves it.

## Done when (automated)

- [ ] The suite's total CPU seconds drop by at least half from the baseline: the CPU seconds the last full run wrote to `docs/tmp/run-all-times` (#931), copied into ## Notes, slowest script first, before any change: each behavior is tested through the smallest piece of code that proves it (a function or one stage, not a whole stubbed `work` run), and checks that repeat each other are merged or deleted. The CPU total on the summary line of the plan's full-suite run proves it.
- [ ] A full-suite run at the default job count, started with load below the core count, finishes green in under 5 minutes elapsed; the summary line's elapsed time proves it.

## Signoff (human)


<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

- [ ]

## Notes

- Decided: the plan's test task proves the two suite-wide lines, because its full-suite run is the one place the whole suite runs, and a worker session cannot run it (#904).

- Decided: the fix is fewer full `work` runs, not faster ones, because six tuning passes on the same scripts did not hold.
- Decided: 5 minutes, because the last two green runs took 278 s and 337 s under load, and cutting full runs leaves room under that.
- Decided: this may grow into its own plan once #931's numbers are in, one task per slow script, because the numbers show which scripts carry the cost.
- Every coverage a deleted check carried stays proven elsewhere: name, for each deleted or merged check, the check that now proves it, under ## Completed.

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

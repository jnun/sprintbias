# Task 738: The run's Cost line counts only real AI sessions

**Feature**: none
**Created**: 2026-11-29
**Plan**: none
**From plan**: 48
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

The end-of-run Cost line on plan 48 read '107h 50m AI in 1861 sessions' for a 3h 25m run with 2 jobs, and later '274h 40m AI in 3468 sessions'. The counts look like they include test-suite stub sessions or nested runs, so the line misleads anyone weighing what a run cost.
## Done when (automated)

- [ ] The Cost line's AI hours and session count include only sessions the run itself launched (workers, gate, proof, breaker, polish lanes)
- [ ] A run with --jobs 2 for 3 hours reports at most about 6 AI hours
- [ ] A test with a stub run journal holding nested and test sessions proves the count

## Signoff (human)

## Notes

## References


# Task 737: AI passes on a large plan finish their job instead of stopping at the turn limit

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

On plan 48 (21 tasks), `plan think 48` stopped at error_max_turns (51) before adding its new tasks to the plan, and polish lane 1 stopped at max_turns (50) twice ('the lane did not finish'). Each cut-off pass left work half done that a person then finished by hand.
## Done when (automated)

- [ ] plan think, polish lanes and the breaker either scale their turn budget with the plan's size or hand off a summary and resume, so a 20-task plan finishes in one command
- [ ] A pass that still hits its limit says so in one line naming what is left, and the next run picks it up
- [ ] A stub test with a low turn cap proves the hand-off

## Signoff (human)

## Notes

## References


# Task 738: The run's Cost line counts only real AI sessions

**Feature**: none
**Created**: 2026-11-29
**Plan**: 52
**From plan**: none
**Depends on**: none
**Dependents**: 737, 774, 775, 756, 759
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-cost.sh
**Refined**: 0
**Reworked**: 0

## Problem

The Cost line reports the wrong totals. A three-hour run once showed hundreds of AI hours. The line also leaves out rework, the cost that matters most. One honest line per run shows whether work is getting faster.

## Done when (automated)

- [ ] The Cost line counts only the AI sessions its own run launched. A three-hour run with two jobs shows about six AI hours or less. `bash docs/tests/test-work-cost.sh`
- [ ] A plan run's Cost line shows how many fix tasks the plan's work filed. The count comes from the task files. `bash docs/tests/test-work-cost.sh`

## Signoff (human)

## Notes

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh


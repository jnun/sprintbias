# Task 897: Fast mode checks the tests keep their data apart before it runs them in parallel

**Feature**: none
**Created**: 2026-12-11
**Plan**: 68
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

In a client project's `--fast` run (4 jobs), two tasks ran the api suite at once against one shared test database and broke each other ("relation users does not exist", stray 500s); the run filed two bugs for it. SprintBias gives each lane its own `SPRINTBIAS_SLOT` so tests can keep data apart, but only help work says so, and nothing checks the project uses it before running test scripts in parallel.

## Done when (automated)

- [ ] Before a parallel run starts, work checks each **Tests** script of the queued tasks: a script that reads `SPRINTBIAS_SLOT` (itself or a file it sources under the test roots), or one listed in config `PARALLEL_SAFE_TESTS`, may run in two lanes at once; two tasks sharing any other Tests script run in one lane, in sequence. `bash docs/tests/test-work-parallel.sh` queues two tasks sharing an unsafe script and sees them in one lane, and two sharing a slot-aware script and sees two lanes.
- [ ] The run prints one line naming the scripts that kept tasks in one lane and the fix (read SPRINTBIAS_SLOT, or list the script in PARALLEL_SAFE_TESTS). `bash docs/tests/test-work-parallel.sh`
- [ ] The profile prompt asks, with the Test command, whether the tests keep their data apart per `SPRINTBIAS_SLOT`, and records the answer under ## Known edges. `bash docs/tests/test-profile.sh`
- [ ] help work and the config template name `PARALLEL_SAFE_TESTS` in one line each. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: an unsafe shared script serializes those tasks, never the whole run, because the other lanes stay safe and fast.
- Consequence: a new config key `PARALLEL_SAFE_TESTS`, because a project may keep data apart by a means a grep cannot see.

## References

docs/sprintbias/lib.sh (sprintbias_lane_slot, the lane grouping near PARALLEL_SHARED_FILES)
docs/sprintbias/scripts/work.sh
docs/sprintbias/help/work.md
docs/tests/test-work-parallel.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/profile.sh, docs/sprintbias/help/work.md, docs/sprintbias.conf, setup.sh, docs/tests/test-work-parallel.sh, docs/tests/test-profile.sh, CHANGELOG.md

# Task 599: polish --break plan:N runs the plan-wide break pass alone, and promote hands it to the agent in emit mode

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: none
**From plan**: 43
**Depends on**: 588
**Dependents**: none
**Parent**: 588
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh, docs/tests/test-promote.sh
**Refined**: 0
**Reworked**: 0

## Problem

Once #588 lands, `promote plan:N` runs the plan-wide break pass, but nothing runs that pass on its own before sign-off, and in emit mode the surrounding agent has no command to run it with. `./sprint.sh polish --break plan:N` already runs breakers over a plan's landed members one task at a time; under `BREAK=plan` it should run the same plan-wide pass #588 built, without signing off, and be what promote hands the agent in emit mode.

## Done when (automated)

- [ ] Under `BREAK=plan`, `./sprint.sh polish --break plan:N` runs the plan-wide pass alone (suite first, one breaker per area, the one suite re-run) through the same function `promote plan:N` calls, writes the plan's `## Break pass` section and stamp, and signs nothing off (`bash docs/tests/test-polish-routing.sh`)
- [ ] A `promote plan:N` after a green `polish --break plan:N` on an unchanged tree reuses both the suite and the break pass with no AI run (`bash docs/tests/test-promote.sh`)
- [ ] In emit mode, `promote plan:N` under `BREAK=plan` prints the `polish --break plan:N` command for the agent and moves nothing; `polish --break plan:N` in emit mode hands the agent one lane prompt per area (one subagent each) (`bash docs/tests/test-polish-routing.sh`)
- [ ] Under `BREAK=on`, `polish --break plan:N` runs today's per-member breakers unchanged; under `BREAK=off` or `--no-break` it prints that the breaker is off and runs nothing (`bash docs/tests/test-polish-routing.sh`)
- [ ] `help/polish.md` describes the plan target under each mode; `./sprint.sh validate --docs` passes

## Signoff (human)

None — a machine proves everything; the plan's human test covers a live `promote plan:N`.

## Notes

- Decided: split out of #588, because #588 carried 11 Done when items (past #591's own `split` line of 8) and this entry point and the emit hand-off are a separate surface over the same pass.
- Decided: the pass lives in the one function #588 builds and both commands call it, because two copies of the lane, suite and stamp logic would drift.
- Decided: under emit mode, promote only prints the command and polish emits one lane prompt per area, because the surrounding agent runs the AI steps in emit mode (moved from #588's Notes).

## References

docs/sprintbias/scripts/polish.sh (the `--break plan:N` branch near line 158)
docs/sprintbias/scripts/promote.sh (emit block near line 975)
docs/sprintbias/help/polish.md

## Plan Think

- **Verdict:** KEEP (new, split from #588) — `polish.sh:158` runs per-member breakers for `plan:N`; under `BREAK=plan` it must call the plan-wide pass instead, and promote's emit block (promote.sh:975) has no break hand-off.

## Questions

**Status: READY**

### Questions for the developer
None — task is fully defined.

## Plan Think

- Verdict: KEEP. `polish --break plan:N` still breaks each landed member on its own (polish.sh:82). It calls the function #618 builds, through #588.
- 2026-11-17 third pass: KEEP, unchanged. The plan-wide function it calls is #618's; members signed off alone are in the pass there, so this entry point needs no case of its own.

# Task 595: A stub replay of a 24-task plan proves the four-stage flow end to end

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: none
**From plan**: 43
**Depends on**: 583, 584, 585, 586, 587, 588, 589, 590, 591, 592, 593
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-plan-replay.sh
**Refined**: 0
**Reworked**: 0

## Problem

Each change above has its own test, but the speedup only shows when they run together on a plan with real shape. A stub replay of a 24-task field plan (shared files, one oversized task, a flaky test, a stalled claim) proves the four-stage flow in seconds instead of a night of live runs.

## Done when (automated)

- [ ] `docs/tests/test-plan-replay.sh` builds a throwaway project (temp dir, stub CLI on `SPRINTBIAS_CLI`, as `docs/tests/test-work-parallel.sh` does; the project tree is untouched afterward, as `docs/tests/learn-sandbox.sh` checks) with a 24-member plan: chains, shared Touching files, one task shaped like the field's oversized task, one flaky targeted test and one stalled `doing/` claim, run with a stub CLI (`bash docs/tests/test-plan-replay.sh`)
- [ ] It asserts that no member reads unproven while its targeted tests pass, and that each dependent launches on the first poll after its prerequisite is proven, before that prerequisite's audit ends (`bash docs/tests/test-plan-replay.sh`)
- [ ] It asserts exactly one plan-wide break pass at `promote plan:N`, with one breaker run per area (`bash docs/tests/test-plan-replay.sh`)
- [ ] It asserts that `plan check` flags the oversized task `split` and `sweep`, that the stalled claim is resumed, and that the flaky test keeps its proof and files one bug (`bash docs/tests/test-plan-replay.sh`)
- [ ] It finishes in under 60 seconds on a laptop (stub pauses at zero or sub-second) and `bash docs/tests/run-all.sh` picks it up by its `test-*.sh` name and passes
- [ ] Edge cases (test.md ## Edge cases): the stalled claim is resumed once and never a second time in the same run; the flaky test files one bug, and a second flake of it files none; a member whose prerequisite is not yet proven never launches early (`bash docs/tests/test-plan-replay.sh`)

## Signoff (human)

None — the stub replay proves this task; the live 10+ task run is the plan's Signoff (human).

## Notes

- Assert on order and counts read from the run's own output and the task files, never on wall time; stub runs vary.
- Decided: the sandbox follows `test-work-parallel.sh` (stub CLI, temp project) and borrows only the untouched-tree check from `learn-sandbox.sh`, because learn-sandbox plays demos and builds no plan.
- Decided: the 60-second limit is a budget the stub pauses are sized to, not an in-test timer assertion, because the Note above rules out asserting on wall time.
- Decided: the stalled claim is backdated past `STALL_MIN` (e.g. `touch -t`) so the run's first stall check catches it, because #586 checks at most once a minute and a test cannot wait a minute.
- Decided: the oversized member copies the #591 field fixture (migration, sign-in rule, signup screen, many suites), because #591 defines the `split` and `sweep` rule this task only replays.
- Decided: the flaky test fails on its first run and passes on the rerun (a counter file in the sandbox), because #585 defines flaky as a failure that does not reproduce.
- Decided: this task adds no new product behavior; a defect the replay finds in a member becomes `./sprint.sh newtask` in plan 43, because each member owns its own behavior.

## References

docs/tests/learn-sandbox.sh
docs/tests/test-work-parallel.sh
docs/tests/run-all.sh
docs/tests/test-promote.sh
docs/tests/test-work-resume.sh
docs/plans/43-plan-first-quality-build-audit-finish-the-plan-one.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (tier ladder and unit script contract: stub CLI, no network in tiers 0-2), `CONTRIBUTING.md` (change steps; a test under docs/tests/ does not ship)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract, the shape of the new test script; `docs/sprintbias/guides/test.md` → ## Edge cases, the cases it covers.
**Terms:**
- None.
**Conflicts:**
- The brief says "in the style of `learn-sandbox.sh`", but that script plays demos and builds no plan; `test-work-parallel.sh` is the stub-CLI plan sandbox → follow `test-work-parallel.sh`, keep learn-sandbox's untouched-tree check (Decided in Notes).
- "Under 60 seconds" against the Note "never on wall time" → the 60 seconds is a budget, not an assertion (Decided in Notes).

**Touching:** docs/tests/test-plan-replay.sh

## Plan Think

- **Verdict:** KEEP — no `docs/tests/test-plan-replay.sh` exists; each member proves only its own piece.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-plan-replay.sh` does not exist.
- `docs/tests/run-all.sh:60` finds every `test-*.sh`, so the new script joins tier 1 without edits.
- `docs/tests/test-work-parallel.sh:43-97` has the stub CLI pattern (event log, per-id pauses, `SPRINTBIAS_CLI`) to reuse.
- The behavior it replays (proof writing, flaky reruns, stall resume, plan-mode audit, plan break pass, longest-chain order, slots, Shape flags) is built by #583-#593, listed under Depends on.

### Remaining work
- Write `docs/tests/test-plan-replay.sh`: a 24-member plan with chains, shared Touching files, the oversized #591-style member, one flaky targeted test and one backdated `doing/` claim, run by `work plan N --jobs` with the stub CLI, then `plan check N` and `promote plan:N`.
- Assert from the stub event log and task files: no member unproven while its tests pass; each dependent starts on the first poll after its prerequisite's Proof line and before that prerequisite's audit-end event; one break pass with one breaker per lane; `split` and `sweep` on the oversized member; one resume of the stalled claim; the flaky test keeps its proof and files one bug.
- Keep stub pauses small enough that the script finishes in under 60 seconds; leave the project tree untouched.

### Questions for the developer
None — task is fully defined.

## Plan Think

- Verdict: KEEP. `docs/tests/test-plan-replay.sh` does not exist yet. It now also covers #618 through #588's dependency, so no edge changes.
- 2026-11-17 third pass: KEEP, unchanged. `docs/tests/test-plan-replay.sh` does not exist; the members-signed-off-alone case is #618's own test, so the replay adds none.

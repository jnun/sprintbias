# Task 783: Run warnings print once per run

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

In plan 46's run, the same two warnings printed at every phase: the project map's Known edges list is too long, and the map may be out of date. Repeated warnings bury the lines that matter.

A bare `./sprint.sh work` runs `plan-start.sh` for each ready plan and `work.sh` once per round (up to four), and each of those runs the project-map check (`sprintbias_profile_check`) on its own, so one run prints the same map lines many times.

## Done when (automated)

- [x] A bare `work` run on a board whose project map is stale (and whose ## Known edges has more than 15 lines) prints each map warning exactly once, before the first stage, and each line names `./sprint.sh profile`. `bash docs/tests/test-work-pipeline.sh`
- [x] Run on their own, `./sprint.sh work count 1` and `./sprint.sh plan start <N>` still print the map warning once each. `bash docs/tests/test-work-pipeline.sh`
- [x] A current map prints no warning line in any of these runs. `bash docs/tests/test-work-pipeline.sh`
- [x] The existing map-check cases still pass. `bash docs/tests/test-profile.sh`

## Signoff (human)

- Run `./sprint.sh work` on a plan in this repo and read the top of the output: each map warning shows once, and the stage lines below read clean.

## Notes

- Decided: the run (`pipeline.sh`) runs the map check once at its start and tells the stages it spawns (`plan-start.sh`, each round's `work.sh`) that the check already ran, so they skip it; a stage run on its own still checks, because each command needs to warn once when the person starts it.
- Decided: the warning text stays as `sprintbias_profile_check` writes it, because each line already names the command that clears it.
- Decided: test with a stale-map board in `test-work-pipeline.sh`, because the repeat comes from the pipeline's stages, which `test-work-landing.sh` never runs.

## References

docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/lib.sh
docs/tests/test-work-pipeline.sh
docs/tests/lib-work-pipeline.sh

## Grounding

**Touching:** docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/plan-start.sh, docs/tests/test-work-pipeline.sh, docs/tests/lib-work-pipeline.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh
**Sources:** `docs/project.md` (project map: Known edges, Checked stamp the check reads), `CONTRIBUTING.md` (change steps, changelog), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change; `docs/sprintbias/guides/test.md` → ## Edge cases
**Terms:**
- None.
**Conflicts:**
- The task's **Tests** named `test-work-landing.sh`, which runs no pipeline stages → the work proves the change in `test-work-pipeline.sh`; Tests field updated.

## Questions

**Status: READY**

### Already complete
- Each map warning line in `sprintbias_profile_check` (`docs/sprintbias/lib.sh`) already names the clearing command (`./sprint.sh profile`).
- None — no once-per-run guard found: `pipeline.sh` calls `plan-start.sh` per ready plan and `work.sh` per round; both call `sprintbias_profile_check` unconditionally. `_SPRINTBIAS_PIPELINE` already marks work.sh as a pipeline stage but is set only after the check runs.

### Remaining work
- Run the map check once at the top of a `pipeline.sh` run; skip it in `plan-start.sh` and `work.sh` when a run started them.
- Add stale-map cases to `test-work-pipeline.sh` (once in a full run, once standalone, none when current).
- One `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: A `work` run checks the project map once at its start and tells the plan starts and work rounds it spawns to skip their own check, so each map warning prints once; `work count N` and `plan start N` alone still check.

Tests run: `bash docs/tests/test-work-pipeline.sh` (78 passed), `bash docs/tests/test-profile.sh` (215 passed). Mutation check: with the pipeline's `_SPRINTBIAS_MAP_CHECKED=1` removed, Test 7 fails (each warning printed 3 times).

### Decided
- Decided: the signal is a dedicated `_SPRINTBIAS_MAP_CHECKED=1`, passed per invocation to `plan-start.sh` and each round's `work.sh` and unset after reading, because `_SPRINTBIAS_PIPELINE` is read after the check and never reaches `plan-start.sh`, and unsetting keeps nested commands (worker sessions) checking normally.
- Decided: the run prints the check's lines to stderr with one blank line after them, between the run header and the first stage, matching how the stages printed it.
- Decided: the warning text stays as `sprintbias_profile_check` writes it (each line names `./sprint.sh profile`).

### Edges found
- Repeat source: each plan start and each work round ran the map check, so a run printed each warning once per stage — now once per run.
- Direct path: `work count N`, `--dry-run` and emit mode exec `work.sh` with no flag set, so it checks once itself.

### Files changed
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/tests/test-work-pipeline.sh
- CHANGELOG.md

**Proof**: 2026-12-02 · bash docs/tests/test-work-pipeline.sh && bash docs/tests/test-profile.sh · pass

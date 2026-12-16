# Task 958: plan start and the readiness gate send a Tests line that names only the whole suite back for a targeted test

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: 965
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-human-test.sh, bash docs/tests/test-policy.sh, bash docs/tests/test-validate-tasks.sh
**Refined**: 0
**Reworked**: 0

## Problem

A task whose only **Tests** entry is the project's whole suite (`TEST_SUITE`, or the map's **Test:**) passes plan start's organize check, so its harness proof runs the full suite. In a client iOS project every proof ran `ios_test.sh` in full (generate the project, build Debug and Release, 570 tests): 13 to 15 minutes per task, as long as the build itself. `test.md` already says each **Tests** entry names a targeted test, but nothing checks it where Tests lines are written. `_org_check` in `plan-start.sh` counts any check as targeted; the readiness gate (`sprintbias_gate_review` in `gate-lib.sh`), the way a task outside a plan reaches next/, never reads **Tests**; and `check_suite_cites` in `validate-tasks.sh` exempts a suite-only line and reports only under `./sprint.sh validate`, which no run calls.

## Done when (automated)

- [x] Goal (a plan member's **Tests** line names a targeted test): one `lib.sh` function, `sprintbias_suite_only FILE [SUITE_KEY]`, prints the suite-only finding when the task's **Tests** line names only the suite (each check matches `sprintbias_is_suite`, by path or by `sprintbias_test_cmd`), and nothing otherwise; a plan's test task, a human test and a project with no suite configured print nothing. `_org_check`, the readiness gate and `check_suite_cites` all call it. `bash docs/tests/test-validate-tasks.sh`
- [x] Goal (targeted tests at plan start): `_org_check` prints `#ID names only the whole suite on its **Tests** line → name the targeted test that proves it` (adding the map's **Test one:** form when the map has one) for such a member, so the organize repair turn rewrites that line. `bash docs/tests/test-human-test.sh`
- [x] A member still suite-only after the repair turn prints that line as a ⚠ and plan start goes on; a member with no check at all still stops plan start, as today. `bash docs/tests/test-human-test.sh`
- [x] Goal (targeted tests for a task outside a plan): the readiness gate's one resume for a READY task (today it asks only for missing ## Grounding lines) also asks for a targeted **Tests** line when that function prints its finding, in the same session; a finding left after it prints one ⚠ line and the verdict stands. `bash docs/tests/test-policy.sh`
- [x] `check_suite_cites` reports a suite-only **Tests** line too; the plan's test task and a human test stay exempt. `bash docs/tests/test-validate-tasks.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: a suite-only line warns after the repair turn and plan start goes on, because a project with no targeted test form must still start a plan; its proof stays correct, only slow.
- Decided: `proof.sh` is unchanged and still runs a suite-only line as the proof, so no task that passes today fails.
- Decided: the gate folds the finding into its existing Grounding resume, so a task gets at most the one extra session it can get today.
- Decided: the new function is the **Tests** loop lifted out of `check_suite_cites` (`validate-tasks.sh:221`), with its human-test and plan-test-task exemptions, because that loop already reads the suite by path and by command; the three callers share it and none repeats the rule.
- Decided: the gate's resume prompt (`gate-lib.sh:410`) lets the session edit the **Tests** line beside ## Grounding, because today it allows ## Grounding only and the fix would be refused.
- Decided: no separate suite-sweep task, because plan check's sweep flag read the phrase "every **Tests** check" in Done when; the change updates no existing suite, and the Done when now reads "names only the suite".
- Source: client feedback on plan 4 (2026-12-14): "Whole suites as a per-task proof: the task has the line, the harness writes it and runs it without checking it."

## References

docs/sprintbias/scripts/plan-start.sh (`_org_check`, the organize repair turn)
docs/sprintbias/scripts/validate-tasks.sh (`check_suite_cites`)
docs/sprintbias/scripts/gate-lib.sh (`sprintbias_gate_review`: the Grounding resume)
docs/sprintbias/lib.sh (`sprintbias_is_suite`, `sprintbias_task_checks`)
docs/sprintbias/guides/test.md (each Tests entry names a targeted test)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/help/plan.md, docs/guides/command-matrix.md, docs/tests/test-human-test.sh, docs/tests/test-policy.sh, docs/tests/test-validate-tasks.sh, docs/tests/test-edge-cases-caps.sh, CHANGELOG.md
**Uses:** docs/sprintbias.conf, docs/tests/lib-work-stub.sh, docs/sprintbias/scripts/work-lib.sh
**Sources:** `docs/guides/running-tests.md` (how we prove work; tier 0–1 test scripts), `CONTRIBUTING.md` (change steps: CHANGELOG bullet under ## Unreleased), `docs/project.md` (**Test:** and **Test one:** forms the finding quotes)
**Standards:** `docs/sprintbias/guides/test.md` → ## Rules (each **Tests** entry names a targeted test; the whole suite runs on its own); `docs/sprintbias/guides/doc-style.md` → ## Instructions (the gate's resume prompt and the organize finding are agent instructions, written positively)
**Terms:**
- None.
**Conflicts:**
- `check_suite_cites` (`validate-tasks.sh`) exempts a task whose only **Tests** entry is the suite, which this task's Done when reverses → the exemption is dropped and the plan-test-task and human-test exemptions stay, as Done when says.
- The gate resume prompt (`gate-lib.sh`, `sprintbias_gate_review`) says "Edit only the ## Grounding section" → the prompt widens to ## Grounding and the **Tests** line, per ## Notes.
- `_org_check` today stops plan start (exit 1) on any finding left after the repair turn → a suite-only finding warns and plan start goes on; a missing check still stops it, per ## Notes.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/lib.sh`: no `sprintbias_suite_only`; `sprintbias_is_suite` (1524), `sprintbias_test_cmd` (1534) and `sprintbias_task_checks` (1460) exist to build on.
- `plan-start.sh` `_org_check` (206) flags only a member with no `check` entry; any suite entry passes, and a finding left after the repair turn exits 1.
- `gate-lib.sh` `sprintbias_gate_review` (402–427) resumes only for `sprintbias_grounding_missing` and limits the edit to ## Grounding.
- `validate-tasks.sh` `check_suite_cites` (221) returns early when the suite is the only **Tests** entry.

### Remaining work
- Lift the **Tests** loop from `check_suite_cites` into `sprintbias_suite_only FILE [SUITE_KEY]` in `lib.sh` (keep the human-test and plan-test-task exemptions; print nothing when no suite is configured).
- `_org_check`: print the suite-only line (with the map's **Test one:** form when present); after the repair turn, keep suite-only findings as ⚠ and exit 1 only on a missing check.
- Gate resume: run when either a Grounding gap or a suite-only finding exists, ask for both in one session, allow editing the **Tests** line, and print one ⚠ for a finding left after it.
- `check_suite_cites`: report the suite-only line through the shared function.
- Cases in `test-validate-tasks.sh`, `test-human-test.sh` and `test-policy.sh`; one `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-policy.sh` — "lib.sh is 6038 lines, over its cap of 6000" and "lib.sh comment blocks are 1-3 line contracts" (lib.sh:1518, then the #961 slot comments): moved `sprintbias_break_lanes` to signoff-lib.sh and cut the comments; passes.
- `bash docs/tests/test-validate-tasks.sh` — "the summary counts each citation" expected 4, got 5 (#43 cites the suite on two Done when lines); fixed the expectation.
- `bash docs/tests/test-policy.sh` — "suite-only Tests: one resume" expected 2 runs, got 1: lib.sh read the repo's config, not the sandbox's; the case sets `SPRINTBIAS_CONFIG_FILE`.
- `bash docs/tests/test-human-test.sh` — "…with no warning" matched the repair turn's own listing; the case now checks for the `⚠` line.

## Completed

**Summary**: One lib.sh function, `sprintbias_suite_only`, now finds a **Tests** line that names only the whole suite, and plan start's organize check, the readiness gate's resume and `validate` all use it.

### Decided
- Decided: the finding reads `names only the whole suite on its **Tests** line → name the targeted test that proves it`, plus ` (the map's **Test one:** form: …)` when the map has one, built once in `sprintbias_suite_only` so plan start, the gate and validate print the same words, because one rule should have one wording.
- Decided: the function leaves its tallies (`_sb_sn`, `_sb_ss`, `_sb_sp`) for a caller that declares them, so `check_suite_cites` keeps its "suite beside a targeted check" line without a second pass over **Tests**, because the loop now lives once.
- Decided: after the repair turn, plan start splits the findings: suite-only lines print as `⚠` and the start goes on; every other finding still stops it with exit 1, as ## Notes decided.
- Decided: the gate's resume prompt holds only the parts that are missing (the Grounding block, the **Tests** block, or both) and always allows editing ## Grounding and the **Tests** line, because one session fixes both and a whole Grounding asks for nothing.
- Decided: `sprintbias_break_lanes` (64 lines, only caller `signoff-lib.sh`) moved from lib.sh into signoff-lib.sh, because lib.sh was already 7 lines over its 6000-line cap (test-policy.sh "Code line caps") before this task added its function; the cap says move code out, not raise it. test-edge-cases-caps.sh Test 10 now loads it from signoff-lib.sh.
- Decided: two comment blocks #961 added to lib.sh (the Test slots header and `sprintbias_slot_claim`) were cut to 3-line contracts, because test-policy.sh "lib.sh comment blocks are 1-3 line contracts" failed on them and is this task's proof; their Decided lines stay whole in #961's task file, and the code is unchanged.
- Decided: `validate`'s count for a suite-only task now includes its Done when citations too (the early return that skipped them is gone), because the exemption was for the suite-only line itself.

### Assumptions
None.

### Edges found
- Configuration: a test that sources the repo's lib.sh reads the repo's `docs/sprintbias.conf` (config lives beside the lib dir), not the sandbox's; the gate case sets `SPRINTBIAS_CONFIG_FILE` to the sandbox's.
- Round trips: a `.py` **Tests** path matches the suite by its `sprintbias_test_cmd` form (`python3 -m pytest -q …`), not its path; covered.
- Neighbors: a suite-only task's Done when lines that cite the suite now report too (validate count for the fixture went 2 → 5).
- Round trips: a `.py` suite (`TEST_SUITE=python3 -m pytest -q tests/suite.py`) with **Tests** `tests/suite.py`: `validate` printed nothing, because `check_suite_cites`'s quick filter looked for the whole pytest command in the file; it now also accepts the suite's last word (validate-tasks.sh:227). Fixed, tested.
- Malformed: a suite configured with its own arguments (`TEST_SUITE=bash docs/tests/run.sh --all`) never matched **Tests** `docs/tests/run.sh --all`, since any argument counted as a filter; `sprintbias_suite_only` now compares the entry with its arguments (lib.sh:1469), and other arguments still read as targeted. Fixed, tested.

### Tests
- `bash docs/tests/test-validate-tasks.sh` — 234 passed: suite_only by path, by command (.py), beside a targeted check, with filter args, human test, Test one form, no suite; validate reports `#43` (guards: a suite-only task passed validate clean).
- `bash docs/tests/test-human-test.sh` — 216 passed: a suite-only member goes to the repair turn with the Test one form; left after it, `⚠` and plan start goes on; a member with no check still exits 1 (guards: client plan proofs ran the full suite per task).
- `bash docs/tests/test-policy.sh` — 367 passed: the gate's one resume names the finding and may edit **Tests**; fixed → no warning; left → one `⚠ … after one resume; verdict stands` (guards: a task outside a plan reached next/ suite-only).
- Also: `bash docs/tests/test-edge-cases-caps.sh` (89 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `./sprint.sh validate`, `/bin/bash -n` on each touched script.

### Rules checked
- Each **Tests** entry names a targeted test (test.md ## Rules) — fail, fixed (docs/sprintbias/lib.sh:1469, docs/sprintbias/scripts/validate-tasks.sh:227)
- Prove work with a targeted test that names what it guards (test.md ## Proving work) — pass (docs/tests/test-validate-tasks.sh:914)
- Agent instructions written positively (doc-style.md ## Instructions) — pass (docs/sprintbias/scripts/gate-lib.sh:420)
- lib.sh line cap and 1-3 line comment contracts (test-policy.sh) — pass (docs/sprintbias/lib.sh:1453)
- Surfaces in step: help, command matrix, CHANGELOG (CONTRIBUTING.md step 3–4) — pass (docs/sprintbias/help/plan.md:39, docs/guides/command-matrix.md:120, CHANGELOG.md:15)

**Breaker**: 11 cases tried · 2 fixed · 0 filed · $0.84

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/scripts/signoff-lib.sh
- docs/sprintbias/help/plan.md
- docs/guides/command-matrix.md
- docs/tests/test-validate-tasks.sh
- docs/tests/test-human-test.sh
- docs/tests/test-policy.sh
- docs/tests/test-edge-cases-caps.sh
- CHANGELOG.md

**Proof**: 2026-12-14 · bash docs/tests/test-human-test.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-validate-tasks.sh · pass

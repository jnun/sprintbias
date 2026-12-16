# Task 965: A Tests entry that names a script the full suite runs counts as the whole suite

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: 967
**Held**: fix #994
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-validate-tasks.sh, bash docs/tests/test-human-test.sh, bash docs/tests/test-work-landing-test-runs.sh
**Refined**: 0
**Reworked**: 0

## Problem

#958 sends a **Tests** line back when its only entry is the whole suite, read by `sprintbias_is_suite` (`TEST_SUITE`, or the map's **Test:**). A project's suite is often a wrapper: mindoverlabs sets `TEST_SUITE="bash docs/tests/suite.sh"`, and `suite.sh` runs `api_pytest.sh` then `ios_test.sh`. Its task #222 names `docs/tests/ios_test.sh` (13 minutes or more: generate, Debug and Release builds, about 600 tests), so the suite check never fires, the work journal counts it as targeted (`test_runs targeted=2 whole=0`), and every proof runs half the full suite.

## Done when (automated)

Delivers plan 76's Goal: a script the full suite runs counts as the suite.

- [x] One `lib.sh` function lists the test scripts the suite command runs: the `TEST_SUITE` script's own file, read for the names of scripts under the project's test roots. #958's suite-only finding treats a **Tests** entry naming one of them, with no filter arguments, as the whole suite. A fixture suite script that lists two scripts proves it both ways. `bash docs/tests/test-validate-tasks.sh`
- [x] Plan start's organize check sends such a line back for a targeted test, as #958 does for the suite itself. `bash docs/tests/test-human-test.sh`
- [x] `_test_runs_step` counts a run of one of those scripts with no filter arguments as whole, not targeted. `bash docs/tests/test-work-landing-test-runs.sh`
- [x] A suite command that is no readable script under the project (`npm test`, a missing file, a script that names no other script) lists nothing, and the suite check and the count behave as today. `bash docs/tests/test-validate-tasks.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: depends on #967, because both change `_TEST_RUNS_PY` and `_test_runs_step`: #967 sets which words are scripts, then this task sorts those scripts into targeted or whole.
- Decided: read the suite script for script names, because a wrapper that lists its parts is the common shape and a name match needs no project setting.
- Decided: a new lister that `sprintbias_suite_only` and `_test_runs_step` both call, with `sprintbias_is_suite` left as the exact match, because proof.sh (line 82) and validate-tasks.sh (line 239) read a suite entry as "runs once, last", and a part of the suite that a task names alone still runs as its proof.
- Decided: read the suite script one level deep, because a wrapper that lists its parts is the shape seen; a part that wraps further parts is rare and costs only today's behavior.
- Decided: match a suite part by its path under a test root, or by its file name when the wrapper builds the path (`"$DIR/ios_test.sh"`), because wrappers commonly call siblings through their own folder.
- Decided: #958 is done (`sprintbias_suite_only` in lib.sh), so it leaves **Depends on**; plan start (`plan-start.sh`) and the readiness gate (`gate-lib.sh`) already call it and pick the change up with no edit.
- Source: audit of mindoverlabs' live run, 2026-12-14 (SprintBias 0.0.173).

## References

docs/sprintbias/lib.sh (`sprintbias_is_suite`, `sprintbias_suite_cmd`, `sprintbias_test_roots`)
docs/sprintbias/scripts/work-lib.sh (`_test_runs_step`)
docs/sprintbias/lib.sh (`sprintbias_suite_only`, #958)
docs/sprintbias/scripts/plan-start.sh (organize check, calls `sprintbias_suite_only`)
docs/sprintbias/guides/test.md (## Edge cases)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/help/plan.md, docs/sprintbias/help/work.md, docs/tests/test-validate-tasks.sh, docs/tests/test-human-test.sh, docs/tests/test-work-landing-test-runs.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/gate-lib.sh

**Sources:** `docs/guides/running-tests.md` (how we prove work; unit-script contract), `CONTRIBUTING.md` (change steps, CHANGELOG bullet)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (the no-script, missing-file and no-parts cases); `docs/sprintbias/guides/build.md` → ## Docs in step
**Terms:**
- None.
**Conflicts:**
- None found.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_suite_only` (lib.sh:1456) and `sprintbias_is_suite` (lib.sh:1445) match only the exact suite command key; no function reads the `TEST_SUITE` script for the scripts it runs.
- `_test_runs_step` (work-lib.sh:472) counts whole only for the suite key, `run-all.sh`, `_TR_NONE` and `_TR_ONE`; a suite part counts as targeted.
- #958 is in done/; plan-start.sh:223 and gate-lib.sh:408 call `sprintbias_suite_only`, so they gain the new rule through it.

### Remaining work
- Add the lib.sh lister of suite parts (one level, under the test roots; empty for `npm test`, a missing file, or a script naming no other script).
- `sprintbias_suite_only` counts a no-argument entry naming a part as a suite check; `sprintbias_is_suite` stays exact.
- `_test_runs_step` classes a no-argument run of a part as whole (after #967 lands).
- Fixture cases in the three named tests, both ways, plus the empty-list cases; one CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-12-15 · sent back: fix pass: `bash docs/tests/test-policy.sh` failed: expected lib.sh comment blocks are 1-3 line contracts, got lib.sh:1453 (8 lines, `sprintbias_suite_parts`), lib.sh:1581 (5), lib.sh:3439 (4) fail the check (lib.sh is not in this task's files) → fix #994

## Completed

**Summary**: A **Tests** entry naming a script the suite wrapper runs, with no filter arguments, now counts as the whole suite in the suite-only check (plan start, the gate, validate) and in the Test runs count, read by a new `sprintbias_suite_parts` in lib.sh.

- [x] `sprintbias_suite_parts` lists the suite script's parts; `sprintbias_suite_only` counts a no-argument part as a suite check — `bash docs/tests/test-validate-tasks.sh` (250 passed)
- [x] Plan start's organize check sends a part-only line to the repair turn — `bash docs/tests/test-human-test.sh` (219 passed)
- [x] `_test_runs_step` counts a no-argument part run as whole — `bash docs/tests/test-work-landing-test-runs.sh` (34 passed)
- [x] `npm test`, a missing suite file and a script naming no script list nothing; checks behave as today — `bash docs/tests/test-validate-tasks.sh`

Also ran `bash docs/tests/test-commands.sh` and `bash docs/tests/test-docs.sh` (help edits): both clean.

### Decided

- Decided: a script counts as a part only where the wrapper runs it (at a command's start, after `bash`/`sh`/`python3`/`exec`/`time`/`env`) or in a `for … in` list; comments, here-documents, multi-line quoted strings, arrays and sourced files name nothing, because this repo's `run-all.sh` names four heavy scripts in a quoted list and two in an emit-mode array that are a small part of its suite, and a plain name match would send their tasks back as suite-only (it lists nothing here, so this repo's checks are unchanged).
- Decided: a built path (`"$DIR/ios_test.sh"`, `"$ROOT/docs/tests/x.sh"`) resolves first with its leading `$VAR/` dropped, then by file name beside the wrapper, and only an existing file under a test root counts, because a wrapper calls its siblings through its own folder and a name that resolves to no file proves nothing.
- Decided: the lister is Python (`shlex`) run once per process and cached by working folder and suite command (`sprintbias_suite_parts_v`); with no `python3` it lists nothing, because shell quoting is what `shlex` parses and the cost is one 25 ms start; validate reads the list once and passes it to each task's check.
- Decided: `_sb_sp` now names only an entry that is the suite itself, so validate's "X is the whole suite" line beside a targeted check stays for the exact suite and a part beside a targeted check is clean, because a part is not the whole suite and its proof is a real run of that part.
- Decided: validate's pre-filter also reads a task that spells a part, because a part-only task never spells the suite's key and would skip the check.

### Edges found

- parsing: a script named only in a comment, a here-document, a quoted list or an array is not a part (fixture `skip.sh`; this repo's `run-all.sh`).
- config: `TEST_SUITE=npm test`, a missing suite file, or a suite script that runs no other script lists nothing.
- filter: a part with filter arguments (`ios_test.sh --only Login`) stays targeted in both checks.
- parsing: a suite line ending in `\` (`bash "$DIR/api.sh" \` then `  && bash docs/tests/ios.sh`, or a multi-line `pytest \` call above the parts) hid that line's parts and every part after it; the lister now joins continued lines (fixed in lib.sh; test-validate-tasks.sh #965 fixture).
- config: with `TEST_SUITE=npm test`, validate's new pre-filter matched the key's last word `test` in every task, so each task ran the full suite check (200 tasks: 3.4 s → 5.5 s); the last word now counts only when it is a path (fixed in validate-tasks.sh; back to 3.4 s, same output).

### New tests guard

- test-validate-tasks.sh #965 block: the lister's output, the suite-only finding for one or all parts, no finding for a filtered part, a part beside a targeted check, a comment-only name, and the three empty-list suites.
- test-human-test.sh #965 block: plan start's organize check sends a part-only member to the repair turn.
- test-work-landing-test-runs.sh Test 5: a no-filter part run counts whole, a filtered one targeted, and an `npm test` suite counts as today.

### Files changed

- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/work.md
- docs/tests/test-validate-tasks.sh
- docs/tests/test-human-test.sh
- docs/tests/test-work-landing-test-runs.sh
- CHANGELOG.md

### Rules checked

- Test each Done when class and its example's class (test.md ## Edge cases) — pass (docs/tests/test-validate-tasks.sh:924)
- Edge classes: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:1522: a `\`-continued line)
- Round trips: each form people type (`./`, `bash`, absolute path, `2>&1 | tail`, `timeout`, `VAR=1`) — pass (docs/sprintbias/scripts/work-lib.sh:546)
- Neighbors: validate, plan start and the gate read the same suite check — pass (docs/sprintbias/scripts/validate-tasks.sh:233)
- Known edges: Bash 3.2 runs the lister and suite check — pass (docs/sprintbias/lib.sh:1471)
- Known edges: performance, keep hot lookups cheap — fail, fixed (docs/sprintbias/scripts/validate-tasks.sh:228)
- Unit test names the failure it guards (`# fail:`) — pass (docs/tests/test-validate-tasks.sh:926)
- Docs in step: help and CHANGELOG — pass (docs/sprintbias/help/work.md, CHANGELOG.md)

**Breaker**: 41 cases tried · 2 fixed · 0 filed · $1.49

**Proof**: 2026-12-15 · bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-human-test.sh; bash docs/tests/test-work-landing-test-runs.sh · pass

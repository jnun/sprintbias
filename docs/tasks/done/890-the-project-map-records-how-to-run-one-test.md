# Task 890: The project map records how to run one test

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: 888
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

A narrow check helps only when the project's test script can run one test. A client project's `ios_test.sh` takes no filter, so even a task that wants one test class runs the builds, the plist checks and every unit test. The project map records only the full command (**Test:**, the same as TEST_SUITE). `profile` should also record how to run one test, so task writers and workers can use it, and should say when a slow test script cannot run one test, so the project gets a task to add a filter.

## Done when (automated)

- [x] The map format (`sprintbias_map_format`) carries a **Test one:** line under ## Commands, the command that runs one test file, class or case (for example `pytest api/tests/test_x.py::test_y`, `bash docs/tests/ios_test.sh --only RetryAfterTests`), and `sprintbias_map_scan` asks the profiler to find it. `bash docs/tests/test-profile.sh`
- [x] When the project's test scripts give no way to run one test, the profiler writes `**Test one:** none` and adds one line under ## Known edges naming the script and the gap (no filter, so each task runs all of it). `bash docs/tests/test-profile.sh` checks the prompt asks for both.
- [x] `sprintbias_proof_rule` (or the orient line the worker reads) points the worker at the map's **Test one:** line for reruns while fixing. `bash docs/tests/test-policy.sh`.
- [x] `./sprint.sh profile check` accepts a map with or without **Test one:**, so existing maps stay valid. `bash docs/tests/test-profile.sh`

## Signoff (human)

## Notes

- Decided: the profiler records the gap under ## Known edges and stops there; adding a filter to a project's own script is that project's task, because SprintBias edits only its own files in a user's project.
- Consequence: the project map gains a **Test one:** line under ## Commands (a command, or `none`), was none, because one map line read by every session costs little context, and **Test one:** is plain words that sit beside **Test:**.
- Decided: `profile check` needs no new code for this, because it already skips ## Commands entries when it path-checks; the work adds assertions in `test-profile.sh` for a map with and without **Test one:** (including a `::`-filter command).
- Decided: the worker pointer is one clear sentence in the `sprintbias_proof_rule` text #888 leaves, held to doc-style.md ## Instructions, because #906 replaces the word caps with that clarity standard.
- Decided: this repo's map gets **Test one:** `bash docs/tests/test-<name>.sh` (each test-*.sh runs alone), written by hand, because the task names it and it matches what `profile` would write.
- Decided: DOCUMENTATION.md ## The project map names the **Test one:** line in one clause, because it lists the map's command lines users read.
- Depends on #888 because both edit `sprintbias_proof_rule` in lib.sh.

## References

docs/sprintbias/lib.sh (sprintbias_map_scan, sprintbias_map_format, sprintbias_profile_check, sprintbias_proof_rule)
docs/tests/test-profile.sh
docs/project.md (this repo's own map; give it a **Test one:** line)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-profile.sh, docs/tests/test-policy.sh, docs/project.md, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/profile.sh, docs/sprintbias/scripts/crew.sh
**Sources:** `docs/sprintbias/lib.sh` (map format, scan, profile check, proof rule), `docs/project.md` (this repo's map, ## Commands), `DOCUMENTATION.md` (## The project map), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `CLAUDE.md` → ## Guiding principles (3. Name in common language; 2. Minimize context cost) for the new line's name and size.
**Terms:**
- None.
**Conflicts:**
- `docs/sprintbias/guides/build.md` ## Docs in step sends a project-map change to ### Doc follow-ups via `./sprint.sh profile`, while this task edits `docs/project.md` directly → edit it by hand, because the task names the line and this repo's map is our own work file; the profiler writes it on the next refresh in user projects.
- `docs/tests/test-policy.sh` caps `sprintbias_proof_rule` at 181 words today, and #888 rewrites that function → build after #888, which waits on #906 to replace the cap with the clarity check; the pointer meets that check.
- #886 also edits `docs/project.md` → Touching holds the two apart.

## Questions

**Status: READY**

### Already complete
- `sprintbias_profile_check` (lib.sh) already skips ## Commands entries when it path-checks (`_sprintbias_map_listed`), so a map with or without **Test one:** checks clean today; `test-profile.sh` covers Commands entries generally (its ## Commands fixture), but no case names **Test one:**.
- Nothing else: `sprintbias_map_format` lists only **Run/Test/Lint/Build** under ## Commands; `sprintbias_map_scan` asks for run/test/lint/build only; `sprintbias_proof_rule` names no single-test form; `docs/project.md` has no **Test one:** line.

### Remaining work
- `sprintbias_map_format`: add a **Test one:** line under ## Commands after **Test:**, with an example, and a RULES line: when no script can run one test, write `**Test one:** none` and one ## Known edges line naming the script and the gap.
- `sprintbias_map_scan`: ask the profiler to find how to run one test file, class or case.
- `sprintbias_proof_rule` (after #888): point reruns while fixing at the map's **Test one:** line, in one clear sentence.
- `test-profile.sh`: assert the format and scan text ask for **Test one:** and the `none` + Known edges case; assert `profile check` passes a map with **Test one:** (a `::` filter) and one without.
- `test-policy.sh`: assert the proof rule names **Test one:**.
- Add **Test one:** to `docs/project.md`, one clause to DOCUMENTATION.md ## The project map, one CHANGELOG bullet under ## Unreleased.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The project map format gains a **Test one:** line (or `none` plus a ## Known edges line naming the script), the profiler scan asks for it, and both proof-rule forms point reruns while fixing at it. Ran `bash docs/tests/test-profile.sh` (342 passed), `bash docs/tests/test-policy.sh` (331 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-work-landing.sh`.

### Decided
- Consequence: the project map gains a **Test one:** line under ## Commands (a command, or `none`), was none, because one map line read by every session costs little context, and **Test one:** is plain words that sit beside **Test:**.
- Decided: the rerun pointer is one line placed in both `sprintbias_proof_rule` forms (harness and default), after the ## Proving work line, because crew and emit sessions fix and rerun too; the harness step 2 text #888 asserts stays word for word.
- Decided: the gap example in the format RULES is `- test speed: ios_test.sh takes no filter, so each task runs all of it`, because Known edges lines use the `<class>: <case>` form.
- Decided: the `none` value is written without backticks, because `sprintbias_map_command` (#888) reads only a backticked value, so `none` never reaches a work prompt as a command.

### Tests added
- `test-profile.sh` Test 6b: the rendered scan + format carry the **Test one:** line, the scan question, the `none` rule and the Known edges gap line (guards a profiler that never records how to run one test).
- `test-profile.sh` Test 7: `profile check` passes a map with a `::`-filter **Test one:** line and does not path-check it (guards existing and new maps both checking clean).
- `test-policy.sh`: both proof-rule forms name the map's **Test one:** line (guards the worker pointer).

### Edges found
- shared fixture: `test-policy.sh` (#888's checks block) assumed this repo's map had no **Test one:** line; once `docs/project.md` gained it, "no Test one: form when the map has none" failed. Fixed by giving that case its own map without the line.

### Files changed
- docs/sprintbias/lib.sh
- docs/tests/test-profile.sh
- docs/tests/test-policy.sh
- docs/project.md
- DOCUMENTATION.md
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-profile.sh && bash docs/tests/test-policy.sh · pass

## Test log
- `bash docs/tests/test-policy.sh` — FAIL: checks: no Test one: form when the map has none (found: Test one:) — the case read the live repo map, which now has the line; fixed with a dedicated map0.md fixture.

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed

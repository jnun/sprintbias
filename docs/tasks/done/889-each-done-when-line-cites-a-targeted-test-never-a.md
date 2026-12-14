# Task 889: Each Done when line cites a targeted test, never a whole-codebase run

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: 888
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-validate-tasks.sh, bash docs/tests/test-proof.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task writers cite the project's whole test script on every Done when line and add a line such as "The full suite stays green. `bash docs/tests/suite.sh`". A worker reads each citation as a run to make, and the full suite is the platform's check, which runs on its own (`./sprint.sh test`, #913) and never inside a plan. **Tests** already accepts arguments after the script (`sprintbias_tests_entries` keeps them), so a task can name the narrow form, for example `docs/tests/ios_test.sh --only RetryAfterTests`. Writers should cite, on each line, the targeted test that checks that outcome, so the worker can prove each piece fast before moving on, and leave the whole-codebase run to the platform suite.

## Done when (automated)

- [x] The task template's Done when hint says each line names the targeted test that proves it (the test file, class or case, with its filter arguments), and that the whole-codebase suite runs on its own, outside the task (the platform suite, and before a release). `bash docs/tests/test-validate-tasks.sh` reads the hint from `docs/tasks/.TEMPLATE-task.md`.
- [x] `test.md` ## Proving work says the same in one line. `bash docs/tests/test-policy.sh`
- [x] `./sprint.sh validate` warns, naming the task and line, when a Done when line or **Tests** names the whole-codebase suite (the script `sprintbias_suite_cmd` resolves: TEST_SUITE, else the map's **Test:** command) with no filter arguments, and the warning names the fix (cite the targeted test; the platform suite runs on its own). Exempt, with no warning: a human test task (**Owner**: human) and a task whose only **Tests** entry is the suite. Report only: the exit code is unchanged. `bash docs/tests/test-validate-tasks.sh` covers a task citing the suite beside a narrow check (warned), one citing a narrow check (clean), a human test (clean), a suite-only task (clean), the suite with filter arguments (clean), and TEST_SUITE unset with a map **Test:** line (warned from the map command).
- [x] The harness proof (`./sprint.sh proof <id>` with no command) runs the targeted entries of **Tests** and leaves each whole-codebase entry to the platform suite, writing `left to the platform suite: <cmd>` on the Proof line, for every task, in a plan or not. A task whose only entry is the suite runs it. `bash docs/tests/test-proof.sh` covers a suite entry beside a targeted one (suite not run, Proof line names it), a suite-only task (suite runs), and an explicit command given to proof (runs as given).
- [x] A **Tests** entry with filter arguments (`docs/tests/x.sh --only Y`) passes validate and reaches `proof` with its arguments intact. `bash docs/tests/test-validate-tasks.sh`, `bash docs/tests/test-proof.sh`

## Signoff (human)

None: the tests above prove every outcome.

## Notes

- Decided: the harness proof defers a whole-codebase entry by itself, so a task written the old way still costs no full run; validate warns, never fails, because an older task citing the suite still works; the warning tells the writer the fix.
- Decided: the rule lives in the template hint and test.md, the two places every writer (chat, chat plan, polish filing, newtask by hand) already reads, so no writer prompt gets its own copy.
- Decided: "whole-codebase" means the script `sprintbias_suite_cmd` resolves (TEST_SUITE, else the map's **Test:** command), compared by its **Tests** path with no filter arguments, because shipped code carries no repo-specific path; this repo's `docs/tests/run-all.sh` is caught because it is our TEST_SUITE. An entry with filter arguments is targeted.
- Decided: a task whose only **Tests** entry is the suite runs it at proof and draws no warning (for example #884, whose outcome is the suite's own timing), because test.md ## Proving work lets a check drive a whole run when the outcome is the whole run.
- Decided: the hint names no `./sprint.sh test` command yet, because that command arrives with #913; #913 adds the name to the hint when it lands.
- Decided: `ship`'s own **Tests** run is out of scope, because this task covers the harness proof; filed as #915.
- Decided: the shared check (is this entry the suite?) is one helper in `lib.sh` or `polish-lib.sh` beside `sprintbias_suite_cmd`, sourced by validate and proof, so both read the suite the same way.
- Depends on #888 because both edit `test.md`.

## References

docs/tasks/.TEMPLATE-task.md
docs/sprintbias/guides/test.md (## Proving work)
docs/sprintbias/scripts/validate-tasks.sh (check_tests_field)
docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/polish-lib.sh (sprintbias_suite_cmd)
docs/sprintbias/lib.sh (sprintbias_tests_entries)
docs/tests/test-validate-tasks.sh
docs/tests/test-proof.sh

## Grounding

**Touching:** docs/tasks/.TEMPLATE-task.md, docs/sprintbias/guides/test.md, docs/sprintbias/lib.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/polish-lib.sh, docs/tests/test-validate-tasks.sh, docs/tests/test-proof.sh, docs/tests/test-policy.sh, docs/sprintbias/help/proof.md, docs/sprintbias/help/validate.md, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias.conf, docs/project.md
**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `docs/sprintbias/help/_registry` (command catalog; no command changes here), `DOCUMENTATION.md` (product manual: what validate and proof report), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work, the rule for which check proves a line; `docs/sprintbias/guides/doc-style.md` for the hint and guide wording; `CLAUDE.md` → Guiding principles (instruct positively) for the warning text.
**Terms:**
- None. The project map lists no glossary.
**Conflicts:**
- The task named the default `docs/tests/run-all.sh` as a suite to match, against CLAUDE.md's rule that shipped files carry no repo-specific path → match the command `sprintbias_suite_cmd` resolves (TEST_SUITE, else the map's **Test:** line); run-all.sh is still caught here as our TEST_SUITE.
- The hint was to name `./sprint.sh test`, which does not exist until #913 → the hint says the suite runs on its own, with no command name; #913 adds it.
- Deferring every suite entry would leave #884 (Tests: only `run-all.sh`) proven without a run, against test.md ## Proving work (a check drives a whole run when the outcome is the whole run) → a suite-only task runs the suite and draws no warning.
- `docs/sprintbias/help/proof.md` says proof runs the task's **Tests** checks → update it in the same task to name the suite deferral.

## Questions

**Status: READY**

### Already complete
- `sprintbias_tests_entries` (lib.sh) already keeps filter arguments after a test path, and `proof.sh` already quotes them onto the command it runs.
- `sprintbias_suite_cmd` (polish-lib.sh) already resolves TEST_SUITE, else the map's **Test:** command.
- `check_tests_field` (validate-tasks.sh) already reports **Tests** problems report-only, per task.
- Nothing yet: no suite warning in validate, no deferral in proof, no targeted-test wording in the template hint or test.md.

### Remaining work
- Template Done when hint and test.md ## Proving work: one line each on citing the targeted test with its filter arguments, the suite running on its own.
- One shared "is the suite" helper beside `sprintbias_suite_cmd`.
- validate: the warning on Done when lines and **Tests**, with the human and suite-only exemptions.
- proof: skip suite entries when a targeted entry exists, add `left to the platform suite: <cmd>` to the Proof line.
- Tests in test-validate-tasks.sh and test-proof.sh for each case listed; a CHANGELOG bullet under ## Unreleased.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Each Done when line and **Tests** entry now cites its targeted test: the template hint and test.md say so, `validate` warns (report only) on a whole-suite citation, and the harness proof leaves a whole-suite **Tests** entry beside a targeted one to the platform suite and names it on the Proof line.

Tests run: `bash docs/tests/test-validate-tasks.sh` (212 passed), `bash docs/tests/test-proof.sh` (193 passed), `bash docs/tests/test-policy.sh` (332 passed), neighbors `test-polish-routing.sh`, `test-polish-lanes.sh`, `test-work-plan-close.sh`, `test-run-all-summary.sh`, `test-proof-command.sh`, `test-done-when.sh`, `test-commands.sh`, `test-docs.sh`, `test-manual-lean.sh`, and `./sprint.sh validate`, all green.

New tests guard:
- test-validate-tasks.sh Test 889: a writer copying the template cited the whole suite on every line (hint wording); a suite citation beside a narrow check is warned on **Tests** and on its Done when line by number, with the fix; a narrow check, a human test, a suite-only task and the suite with filter arguments stay clean; exit stays 0; a project with no TEST_SUITE but a map **Test:** line is still warned; no suite named anywhere warns nothing.
- test-proof.sh Test 8: a task citing the suite beside its own check ran the whole suite on every proof; a suite-only task (#884) must still run it; a narrowed suite entry (`--fast`) runs; an explicit command to proof runs as given; a filter argument (`--only RetryAfterTests`) reaches the run intact.
- test-policy.sh: test.md ## Proving work holds the targeted-test line.

### Files changed
docs/tasks/.TEMPLATE-task.md
docs/sprintbias/guides/test.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/scripts/proof.sh
docs/sprintbias/help/proof.md
docs/sprintbias/help/validate.md
DOCUMENTATION.md
CHANGELOG.md
docs/tests/test-validate-tasks.sh
docs/tests/test-proof.sh
docs/tests/test-policy.sh

### Decided
- Decided: `sprintbias_suite_cmd`, `sprintbias_suite_source` and `_sb_conf_suite_cmd` move from polish-lib.sh to lib.sh beside the new `sprintbias_is_suite`, and polish-lib's `sprintbias_map_suite_cmd` is deleted for lib.sh's `sprintbias_map_command Test` (same read), because validate and proof source only lib.sh and one suite reader keeps validate, proof and polish in step.
- Decided: `sprintbias_is_suite` compares by `_sprintbias_cmd_key` (bash/sh and ./ dropped, spaces squeezed), so `docs/tests/run-all.sh` and `bash docs/tests/run-all.sh` both match and any filter argument makes the entry targeted.
- Decided: the deferral sits before ` · pass` on the Proof line (`… · left to the platform suite: <cmd> · pass`), because every Proof reader takes the last ` · ` field as the result.
- Decided: validate names the Done when line by its line number in the file, and prints its warnings in their own "Whole-suite citations (report only)" section with a "Suite cites:" summary count, because they are a different fix from the Tests-field integrity lines.
- Decided: validate skips a task whose file never spells the suite's key before any parse, because the check ran 7.8 s over this repo's 144 open tasks without it and about 1 s with it.
- Decided: help/validate.md and DOCUMENTATION.md's **Task sections** line gain the rule in the same change, because both describe what validate reports and what a Done when line holds.
- Consequence: `./sprint.sh validate` prints a new report-only "Whole-suite citations" section and "Suite cites:" count, and `proof` with no command writes `left to the platform suite: <cmd>` on the Proof line in place of running the suite beside a targeted entry, was every **Tests** entry run at proof and no suite warning, because a task's proof checks its own outcomes fast and the platform suite runs the whole codebase on its own.

### Edges found
- Round trips: the suite cited as `docs/tests/run-all.sh` with no `bash` prefix (#904 here) is caught like the `bash` form.
- Empty: no TEST_SUITE and no map **Test:** line warns nothing and defers nothing.
- Neighbors: polish, plan close and run-all summary still read the moved suite helpers (their tests pass).

**Proof**: 2026-12-11 · bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-proof.sh · pass

## Test log

- 2026-12-11 · bash docs/tests/test-validate-tasks.sh · "suite beside a narrow check: the Done when line warned by number" · expected line 10, the fixture's suite line is line 9; the test's count was wrong, fixed in the test.
- 2026-12-11 · bash docs/tests/test-policy.sh · "lib.sh comment blocks are 1-3 line contracts" · the new `sprintbias_is_suite` comment ran 4 lines; cut to 3.

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed

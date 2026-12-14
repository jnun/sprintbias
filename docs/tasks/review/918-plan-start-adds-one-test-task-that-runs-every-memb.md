# Task 918: Plan start adds one test task that runs every member's tests, then the full suite

**Feature**: none
**Created**: 2026-12-13
**Plan**: 71
**From plan**: none
**Depends on**: 920, 922
**Dependents**: 911, 921
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-plan-close.sh, bash docs/tests/test-plan-board.sh, bash docs/tests/test-validate-tasks.sh
**Refined**: 0
**Reworked**: 0

## Problem

Each member's **Tests** run once, when it lands, and never again, so a later
member can break an earlier member's work and the plan closes unaware. The
project's full suite runs in polish, a separate stage with its own fixing lanes.
A plan needs one task, made when the plan is staged, that runs after every
member lands: it reruns each member's own tests in order, then the full suite,
and sends every failure to the fix pass (#922). People and agents already read,
run and track tasks, so the plan's final check is a task like any other.

## Done when (automated)

- [x] `./sprint.sh plan start N` adds one task, `Tests for plan N: <plan title>`, listed last among the plan's members. Its **Depends on** names every other member except person-only tasks. Its **Tests** lists each member's targeted **Tests** entries once, in dependency order, followed by the full suite (TEST_SUITE, else the map's **Test:** command). Whole-suite entries on members (`sprintbias_is_suite`) are left out of the member part. `bash docs/tests/test-work-plan-close.sh`
- [x] A re-run of `plan start`, and `plan check N`, refresh the test task's **Depends on** and **Tests** when members are added, dropped or retested, and never create a second test task. `bash docs/tests/test-plan-board.sh`
- [x] `work` runs the test task with no AI session once every dependency has landed. The harness runs the members' targeted tests first, each once, stopped at TEST_TIMEOUT, and reruns a failed command alone once, as `_sb_polish_suite` does today. While any member test fails, the full suite does not run: the failures go straight to the fix pass. The full suite runs once, last, only after every member test passes. When every command passes, the test task lands in review/ with its Proof line. `bash docs/tests/test-work-plan-close.sh`
- [x] The failing commands go to `sprintbias_fix_pass` (#922). Its fix tasks join the test task's **Depends on**, and the same run works them with the normal worker, side by side where their files allow. The test task then runs again, starting with only the commands that failed. On a fixture where member B breaks a script that checks member A's file, the run files a fix task against #A, lands it, and the rerun passes. `bash docs/tests/test-work-plan-close.sh`
- [x] `ship plan:N` closes the plan only when its test task is in review/ or done/ with a passing Proof line on the files as they are now. A plan with no targeted tests and no suite gets no test task, and closes as it does today. `bash docs/tests/test-work-plan-close.sh`
- [x] `./sprint.sh validate` reads a **Tests** file that does not exist yet, on a backlog/, next/ or doing/ task, as new work: `→ new: the task writes it`, with no warning and no change to the exit code. It keeps `file not found` for review/ and done/. `bash docs/tests/test-validate-tasks.sh`
- [x] The test task's Proof line names every command it ran, the full suite included, with no `left to the platform suite` part, and `./sprint.sh validate` reads the test task's suite entry as allowed, as it does for the human test, with no `is the whole suite` line. `bash docs/tests/test-validate-tasks.sh`
- [x] `help plan`, `help work`, `help ship`, the manual's plan section, `test.md` and `docs/guides/command-matrix.md` each say in one line that plan start adds the plan's test task: it runs every member's tests, then the full suite, after every member lands, and each failure goes to the fix pass. `bash docs/tests/test-docs.sh` and `bash docs/tests/test-commands.sh`

## Signoff (human)

## Notes

- Decided: the test task is created when the plan is staged (plan start) and holds both the members' tests and the full suite, because one final task that tests the plan against the whole project is the plan's single quality gate (person's call, 2026-12-13).
- Decided: the plan's test set is the members' own **Tests**, with no separate plan-level list, because the members already name what proves them and a second list drifts when members split, merge or drop.
- Decided: the test task gets no AI session, because it builds nothing; the harness runs its proof on the same no-session path `_work_task` uses for a proven, complete task.
- Decided: a member may name a test file it has not written yet, because the member that proves its work writes the test, and the proof runs at landing, after the file exists. `validate` reads such a file as new work.
- Decided: cheap checks first. Member tests run before the full suite, and the suite waits until they pass, so a failing round never pays for a full suite run.
- Decided: the suite runner (reruns, hang handling, flaky filing) moves from `polish-lib.sh` to `signoff-lib.sh`, beside `sprintbias_fix_pass`. The plan's close logic then lives in one small file, and #911 can delete polish without losing it.
- Decided: a command that fails and then passes its one rerun counts as a failure for the test task and goes to `sprintbias_fix_pass` as a flaky test, because #922 makes every flaky test a fix task, and the test task's rerun waits on that fix like any other.
- Decided: the harness proves the test task by passing its commands to `./sprint.sh proof <id> "<cmd>"` one by one, in run order, because given commands run as written, and `proof.sh` sets a suite entry aside only when it reads **Tests** itself.
- Decided: `validate`'s suite-citation check (`check_suite_cites`) exempts the plan's test task, found by its **From plan** and title, as it exempts the human test, because the full suite is the test task's job.
- Consequence: each staged plan gains one task people read, `Tests for plan N: <plan title>`, listed last among its members, was none (the polish stage ran the suite outside any task), because the plan's final check reads, runs and tracks like any task. The glossary in `DOCUMENTATION.md` gains a **test task** entry beside **human test**.
- Model the task on `sprintbias_plan_ensure_human_test` in `signoff-lib.sh`: created at the same point in `plan-start.sh`, refreshed by `plan check`, one per plan, found by its **From plan** and title.

## References

docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/signoff-lib.sh (sprintbias_plan_ensure_human_test, sprintbias_fix_pass)
docs/sprintbias/scripts/polish-lib.sh (_sb_polish_suite)
docs/sprintbias/scripts/work.sh (_work_task, _proof_step)
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/lib.sh (sprintbias_is_suite, sprintbias_suite_cmd, _sprintbias_cmd_key, sprintbias_tests_entries)
docs/sprintbias/scripts/proof.sh (suite entries set aside beside targeted ones)
docs/sprintbias/scripts/flaky-lib.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/help/plan.md, docs/sprintbias/help/work.md, docs/sprintbias/help/ship.md, docs/sprintbias/guides/test.md, DOCUMENTATION.md, docs/guides/command-matrix.md, CHANGELOG.md, docs/tests/test-work-plan-close.sh, docs/tests/test-plan-board.sh, docs/tests/test-validate-tasks.sh
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/pipeline.sh, docs/tests/lib-work-pipeline.sh, docs/tests/lib-plan-lifecycle.sh
**Sources:** `DOCUMENTATION.md` (product manual and glossary: plan section, lands, human test), `docs/sprintbias/help/_registry` (command catalog; no row changes), `docs/guides/command-matrix.md` (command surfaces), `docs/guides/running-tests.md` (test ladder; full suite once per plan at close), `CONTRIBUTING.md` (change steps: help, manual, matrix, CHANGELOG in step)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the help, manual and test.md lines; `docs/sprintbias/guides/test.md` → ## Proving work, for the fixture cases; None other — the task's shape follows `sprintbias_plan_ensure_human_test`.
**Terms:**
- **lands** — moves to `review/` with a proof line, `**Proof**: YYYY-MM-DD · <targeted test commands> · pass`, which `./sprint.sh proof <id>` writes.
- **human test** — one `**Owner**: human` task per plan gathering the person-only checks into one walkthrough; `ship plan:N` closes it with the plan; after `--test-later`, `ship --accept <id>` closes the test.
- **person-only task** — an `**Owner**: human` task with no `## Results` section (a store listing, an approval); agents leave it where it sits and the person closes it with `./sprint.sh ship --accept <id>`; it holds a dependent only with `**Safety hold**: <why>`.
- **test task** — not in the glossary; read as the plan's one harness-run task, `Tests for plan N: <plan title>`; this task adds the entry (see the Consequence in ## Notes).
**Conflicts:**
- The task template and `check_suite_cites` say the whole-codebase suite runs outside a task, and `proof.sh` sets a suite entry beside targeted ones aside, while the test task's **Tests** ends with the full suite → the test task is the exception: the harness passes every command to `proof` explicitly and `check_suite_cites` exempts it (Decided lines in ## Notes).
- The glossary's **lands** reads "<targeted test commands>", while the test task's Proof line also names the full suite → the test task's Proof line names the suite too; the glossary entry for **test task** says so (Doc follow-up if the **lands** wording needs a note).
- `_sb_polish_suite` reads a command that passes its rerun as green and files a flaky bug, while #922 makes every flaky test a fix task → the test task follows #922 (Decided line in ## Notes); the moved runner keeps its rerun and hang handling.
- `ship plan:N` closes today on `docs/tmp/polish-plan-N.pass` → this task adds the test-task Proof gate beside it; #911 removes the polish stamp and stage.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `plan-start.sh` and `plan-check.sh` create and refresh only the human test (`sprintbias_plan_ensure_human_test` in `signoff-lib.sh`); no test task exists.
- `sprintbias_fix_pass` is absent; #922 builds it.
- `_sb_polish_suite` (reruns, hang handling, flaky filing) still lives in `polish-lib.sh`.
- `validate-tasks.sh` `check_tests_field` prints `file not found` in every folder; `check_suite_cites` exempts only the human test and suite-only tasks.
- `ship.sh` closes a plan on the polish stamp, not on a test task's Proof line.

### Remaining work
- Create and refresh the test task at plan start and plan check, one per plan, last among members, with dependency-ordered member **Tests** and the suite.
- Run it in `work` with no AI session: member tests first with one rerun each, the suite last only when they all pass, Proof through `proof` with explicit commands.
- Send failures to `sprintbias_fix_pass`, add the fix tasks to its **Depends on**, rerun only the failed commands after they land; prove it on the member-B-breaks-A fixture.
- Gate `ship plan:N` on the test task's passing Proof line; no test task when there are no tests and no suite.
- `validate`: `→ new: the task writes it` for unwritten files on backlog/, next/, doing/; exempt the test task from the suite-citation line.
- Move the suite runner to `signoff-lib.sh`; update help plan/work/ship, the manual (plan section and glossary), `test.md`, `command-matrix.md`, CHANGELOG.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `plan start` (and `plan check N`) now adds and refreshes one test task per plan, `Tests for plan N: <plan title>`, which `work` runs with no AI session once every other member lands (member tests first, the full suite last), sending each failure to the fix pass and rerunning after the fixes land; `ship plan:N` closes only on its fresh pass, and `validate` reads unwritten Tests files on open work as new.

Tests run: `bash docs/tests/test-work-plan-close.sh` (92 passed), `bash docs/tests/test-plan-board.sh` (129 passed), `bash docs/tests/test-validate-tasks.sh` (222 passed); neighbors for code this changed: `test-docs.sh`, `test-commands.sh` (clean), `test-policy.sh` (351 passed; it caught lib.sh and work.sh over their line caps, fixed by moving code to work-lib.sh), `test-proof.sh` (198, proof.sh's writer moved), `test-human-test.sh` (160), `test-work-plan-set.sh` (15, follow-ons moved).

What each new check guards:
- test-work-plan-close.sh Test 12: a later member (B) breaking an earlier member's (A) check and the plan closing unaware; a second test task on a re-run; the test task getting an AI session; the suite running while a member test fails; a rerun paying for every command before the one that failed; a test that passes only on its rerun staying in the plan; a plan closing on a pass from older code (stale stamp, ship runs it first); a plan with nothing to test gaining an empty task.
- test-plan-board.sh: a member added, dropped or retested after plan start never reaching the test task; the test task losing its last place; a landed test task keeping its pass after members changed.
- test-validate-tasks.sh Test 918: a worker's new test file warning on every validate; review/ losing `file not found`; the test task warned for citing the suite it runs.

### Decided
- Decided: a refresh that only reorders the test task's **Tests** (a fix task landing moves its command in dependency order) rewrites the order and leaves a landed test task in review/ with its Proof line, because the same commands passed; plan 71's close hit it. Guarded in `test-plan-board.sh`.
- Decided: the harness runs each command once itself and writes the Proof line with proof's writer (`sprintbias_write_proof`, moved from proof.sh into signoff-lib.sh), in place of calling `./sprint.sh proof` per command, because proof would run every command, the full suite included, a second time.
- Decided: the runner reads its commands from the plan's members at run time (`sprintbias_plan_test_cmds`), and the task's **Tests** is the record people read, because a suite spelled with `;` or `&&` does not parse back as entries.
- Decided: the test task waits on every member except `**Owner**: human` ones (person-only tasks and the human test), because person work never holds the build and the human test closes with the plan.
- Decided: a refresh that changes **Depends on** or **Tests** sends a landed test task back to next/ with its Proof line cleared, because its pass no longer covers the members.
- Decided: freshness is a fingerprint stamp, `docs/tmp/plan-test-N.pass` (the same code fingerprint polish uses), because the Proof line carries only a date.
- Decided: `ship plan:N` runs a missing or stale test task inline (no AI), as it runs polish today; a failure files fixes, moves nothing, exits 1; polish stays beside it until #911 removes it.
- Decided: the test task runs alone in a work run (it waits for running jobs; others wait for it), because a worker editing files mid-suite would file false failures.
- Decided: fix tasks the test task files move from backlog/ to next/ stamped READY and join the running pool, because the fix pass fills their Problem, Done when and Tests; research tasks (round 10) join **Depends on**, stay in backlog/, and stop the run.
- Decided: the commands that failed are kept in `docs/tmp/plan-test-<id>.failed`; the rerun runs them first, then the other member commands, then the suite, because the Proof line must name every command on the files as they are.
- Decided: the test task gets no breaker, no polish lane and no follow-up listing (`sprintbias_break_task`, `sprintbias_polish_members`, `sprintbias_plan_followups` skip it), because it builds nothing.
- Decided: members' **Dependents** lines are not rewritten to name the test task, because that edits every member file while workers hold them, and validate checks no reciprocity.
- Decided: in emit mode the test task's Problem tells the agent to run each command and record it with `./sprint.sh proof <id> "<command>" …`; proof.sh runs a test task's suite entry in place of setting it aside.
- Decided: `_take_follow_ons` and the test-task helpers moved from work.sh to work-lib.sh, because work.sh's line cap (test-policy.sh) says move code out.
- Consequence: each staged plan gains one task people read, `Tests for plan N: <plan title>`, listed last among its members, was none (the polish stage ran the suite outside any task), because the plan's final check reads, runs and tracks like any task. The glossary in `DOCUMENTATION.md` gains a **test task** entry beside **human test**.
- Consequence: a run journal gains a `plan_tests_failed` event (task, failed count, fixes, research), was none, because each red test-task round must be visible in the run's record.

### Edges found
- Again and after: plan start re-run and plan check on an unchanged plan make no second test task; a member added, dropped or retested refreshes it.
- Neighbors: a member whose **Tests** names the suite beside its own test keeps the suite out of the member part (it runs once, last); a plan file with `## Members` in place of `## Member tasks` still keeps the test task last.
- Empty: a plan with no targeted tests and no suite gets no test task.
- Flaky: a command that passes only on its rerun counts as a failure and stops the suite.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/signoff-lib.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/work-lib.sh
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/help/plan.md
docs/sprintbias/help/work.md
docs/sprintbias/help/ship.md
docs/sprintbias/guides/test.md
DOCUMENTATION.md
docs/guides/command-matrix.md
CHANGELOG.md
docs/tests/test-work-plan-close.sh
docs/tests/test-plan-board.sh
docs/tests/test-validate-tasks.sh

**Proof**: 2026-12-13 · bash docs/tests/test-work-plan-close.sh; bash docs/tests/test-plan-board.sh; bash docs/tests/test-validate-tasks.sh · pass

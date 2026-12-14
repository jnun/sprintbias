# Task 922: Every failure goes through one fix pass

**Feature**: none
**Created**: 2026-12-13
**Plan**: 71
**From plan**: none
**Depends on**: none
**Dependents**: 918
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-plan-close.sh, bash docs/tests/test-human-test.sh, bash docs/tests/test-promote.sh, bash docs/tests/test-proof.sh
**Refined**: 0
**Reworked**: 0

## Problem

A failure found after a task lands is handled four different ways today: polish
fixes it in place in a lane with undo and repair rounds, polish files a
full-suite fix task, the human test's `- fail:` lines file fix tasks, and the
flaky-test helpers file bugs and fix nothing. Each path has its own caps,
wording and report. A failure should have one handler, the fix pass: it fixes
what is fixable, records every bug it fixes, and stops before it loops. Fix if
fixable is the rule; finding who caused a failure is only how the fix pass picks
an owner.

## Done when (automated)

- [x] One function in `signoff-lib.sh`, `sprintbias_fix_pass`, takes failing commands, each with its exit code and failure lines, and files one fix task per command with `sprintbias_file_fix_task`: **Plan**: N, **Found by**: agent, the failing command as its **Tests**, the failure lines in its Problem. The fix task names the failing command in its Done when. `bash docs/tests/test-work-plan-close.sh`
- [x] Each fix task names an owner in **Fixes**: the member whose **Tests** holds the failing command, else the member whose ### Files changed overlap the files the failure lines name. A failure no member owns also gets a bug report through `newbug`, with the failure lines, its steps to reproduce and the fix task's id. The report stays in docs/bugs/ while the fix task is open, so `status` counts it, and it is removed when the fix lands (a passing Proof line from `proof.sh`). `bash docs/tests/test-work-plan-close.sh` and `bash docs/tests/test-proof.sh`
- [x] A command that fails and then passes on its one rerun is a flaky test, at a task's landing (`proof.sh`) or at the plan's close, and it still gets a fix task, because a flaky test is a bug that hides real failures. The fix task makes the test pass on every run, or deletes it when another test proves the same behavior. A command stopped at TEST_TIMEOUT is a failure like any other, with no rerun. `bash docs/tests/test-work-plan-close.sh`
- [x] A failing command already covered by an open fix task gets a dated note on that task's ## Test log, not a second task. `bash docs/tests/test-work-plan-close.sh`
- [x] The human test's `- fail:` lines and `ship --reject` go through `sprintbias_fix_pass`, so every fix task reads the same. A failure with no command keeps today's owner (the human test, or the rejected task) and its **Tests**; `--reject` still adds its ## Known edges line. `bash docs/tests/test-human-test.sh` and `bash docs/tests/test-promote.sh`
- [x] The fix pass counts its rounds per plan in the plan's ## Fix pass section: one line per round, with its failing commands and their fix tasks. Rounds 1 to 10 file fix tasks. A call after round 10 files no fix task: each command still failing gets one backlog/ task, `Research: <command> still fails after 10 fix rounds`, with every round's failure lines and the fix tasks already tried. The plan stays open, the function returns a distinct status, and the run ends naming the research task. `bash docs/tests/test-work-plan-close.sh`

## Signoff (human)

## Notes

- Decided: one handler for every failure, because four paths drift apart and each one needs its own tests.
- Decided: a flaky test is fixed or deleted, never kept as it is, because a check that cries wolf trains everyone to ignore a red run.
- Decided: every failure is fixed, whoever caused it and whenever it started, because the goal is a working codebase. The owner decides only where the fix task points (person's call, 2026-12-13).
- Decided: a failure no member owns also files a bug report, because such a bug sits outside the plan's goal and the inbox is where it stays visible until its fix lands.
- Decided: the cap is 10 rounds, then a research task in backlog/, because a failure that 10 focused fixes cannot clear needs study, not another round (person's call, 2026-12-13).
- Decided: the existing reruns and hang handling in `_sb_polish_suite` and the flaky helpers in `flaky-lib.sh` are reused, so the suite runner keeps its tested behavior.
- Decided: tests go in existing scripts. `test-work-plan-close.sh` covers the plan's close, `test-human-test.sh` the human test, `test-promote.sh` the reject path and `test-proof.sh` the bug removal at landing.
- Decided: rounds 1 to 10 each file fix tasks, and the call after round 10 files research tasks, because "fails after 10 fix rounds" means ten fixes were tried. This only sharpens the wording of the person's 10-round cap.
- Decided: `sprintbias_fix_pass` returns 0 when it filed fix tasks and a separate non-zero status when it filed research tasks, so its caller (#918's test task) ends the run in place of another round.
- Decided: the research task is not a plan member and carries the plan id in its Problem, because the plan already stays open while its test task is red, and a backlog/ member would hold the plan in a queue no run works.
- Decided: the bug report carries a `**Fix task**: #N` line, and `proof.sh` removes each open bug naming the task it just proved (`git rm || rm`), because every landing (work's `_proof_step` and a manual `proof`) passes through that one passing branch.
- Decided: an open fix task covers a command when it is outside done/ and its **Tests** is that exact command, because the fix pass writes the command there verbatim.
- Decided: an owner ties break by plan member order (a command in two members' **Tests**, or equal file overlap), because the order is stable and readable.
- Decided: every call for a plan records a round, the human test and `--reject` included, and a call with no plan records none, because one counting rule keeps the cap simple.
- Decided: a flaky rerun at a task's own landing (`proof.sh` calling `sprintbias_flaky_bug`) also goes through `sprintbias_fix_pass`, with that task as owner, because one handler means every flaky test becomes a fix task (person's rule, 2026-12-13: one clean way to handle failures). `flaky-lib.sh`'s bug filing then has no caller and is removed.
- Decided: `sprintbias_file_fix_task` gains the command as **Tests** for an owned fix, in place of the owner's tests, because the fix is proven by the command that failed.

## References

docs/sprintbias/scripts/signoff-lib.sh (sprintbias_file_fix_task)
docs/sprintbias/scripts/polish-lib.sh (_sb_polish_suite, _sb_suite_files, _sb_polish_file)
docs/sprintbias/scripts/flaky-lib.sh (sprintbias_flaky_bug, sprintbias_flaky_run_bug)
docs/sprintbias/scripts/ship.sh (sprintbias_human_test_file_failures, --reject)
docs/sprintbias/scripts/create-bug.sh
docs/tests/test-work-plan-close.sh
docs/tests/test-human-test.sh
docs/tests/test-promote.sh
docs/tests/test-proof.sh
docs/sprintbias/scripts/proof.sh (the passing branch that writes **Proof**)
docs/sprintbias/help/ship.md (--reject, human test failures)

## Grounding

**Touching:** docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/polish-lib.sh (its flaky filing only), docs/sprintbias/help/ship.md, docs/sprintbias/help/proof.md, docs/sprintbias/help/polish.md, docs/sprintbias/default.conf, docs/sprintbias/lib.sh (_sprintbias_write_field only), docs/guides/command-matrix.md, docs/tests/test-work-plan-close.sh, docs/tests/test-human-test.sh, docs/tests/test-promote.sh, docs/tests/test-proof.sh, docs/tests/test-proof-command.sh, docs/tests/test-proof-command-lock.sh, docs/tests/test-polish-routing.sh, docs/tests/lib-proof-command.sh, CHANGELOG.md, new tasks via ./sprint.sh newtask
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/create-bug.sh, docs/sprintbias/scripts/create-task.sh, docs/tests/lib-work-pipeline.sh

**Sources:** `docs/sprintbias/help/ship.md` (what `--reject` and the human test's failures file), `DOCUMENTATION.md` (the manual's `ship --reject` line), `docs/guides/running-tests.md` (test ladder; no new script), `CONTRIBUTING.md` (change steps, CHANGELOG)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the fix task, bug report and research task wording; `docs/sprintbias/guides/build.md` → ## Every change, for moves and deletes through `git mv || mv`, `git rm || rm`
**Terms:**
- None. (The map lists no glossary.)
**Conflicts:**
- `sprintbias_file_fix_task` writes the owner's **Tests** on an owned fix, and the task wants the failing command → an owned fix from the fix pass takes the command as **Tests**; `--reject` and the human test, with no command, keep the owner's.
- `proof.sh` and `_sb_polish_suite` file flaky-test bugs, and the task makes a flaky command a fix task → both go through the fix pass; `flaky-lib.sh`'s bug filing is removed.
- `test-work-plan-close.sh` tests polish today, and #911 rewrites it when polish retires → this task adds its fix-pass checks as their own section that calls `sprintbias_fix_pass` directly, so #911 keeps them.
- Removing `flaky-lib.sh`'s bug filing breaks the flaky assertions in `test-proof-command.sh`, `test-proof-command-lock.sh` and `test-polish-routing.sh`, and the help pages `proof.md` and `polish.md` describe the bugs → those scripts and pages move to fix tasks in this change; polish's flaky filing goes through the fix pass, and the rest of polish stays for #911.
- The breaker prompt in `lib.sh` (#920's file) still tells the breaker to file a flaky test with `newbug` → left as it is here; filed as a follow-up task.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_fix_pass` and a plan's ## Fix pass section exist nowhere under docs/sprintbias/ or docs/tests/.
- `sprintbias_file_fix_task` (signoff-lib.sh) files a fix task for a review/ or done/ task or a plan-level unattributed fix, with no owner lookup, no dedupe and no bug report.
- `sprintbias_human_test_file_failures` and `--reject` (ship.sh) call `sprintbias_file_fix_task` directly.
- `_sb_polish_suite` and `_sb_polish_flaky_file` (polish-lib.sh) file flaky-test bugs through `flaky-lib.sh`; nothing files a fix task for a flaky command.

### Remaining work
- Add `sprintbias_fix_pass` to signoff-lib.sh: owner lookup, one fix task per command with the command as **Tests**, dedupe onto an open fix task, the unowned bug report with `**Fix task**: #N`, flaky as a fix task.
- Record rounds in the plan's ## Fix pass section; after round 10 file `Research: …` backlog/ tasks and return a distinct status.
- Route the human test's `- fail:` lines and `--reject` through it, keeping the `- filed #N:` marking and ## Known edges.
- Remove the bug report in proof.sh's passing branch.
- Add the checks to test-work-plan-close.sh, test-human-test.sh, test-promote.sh and test-proof.sh; keep help/ship.md accurate; one CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every failure found after a task lands (a plan's failing commands, a flaky test at proof, the human test's `- fail:` lines, `ship --reject`) now goes through one function, `sprintbias_fix_pass` in signoff-lib.sh, which files one fix task per command on its owner, notes an open one, files a bug report when no member owns it, counts rounds in the plan's ## Fix pass and files research tasks after round 10.

Tests run: `bash docs/tests/test-work-plan-close.sh`, `bash docs/tests/test-human-test.sh`, `bash docs/tests/test-promote.sh`, `bash docs/tests/test-proof.sh` (the task's **Tests**), plus the neighbors whose assertions this change moves: `test-proof-command.sh`, `test-proof-command-lock.sh`, `test-polish-routing.sh`, `test-plan-board-index.sh`, `test-promote-plan-members.sh`, `test-docs.sh`, `test-commands.sh`. All green.

What each new check guards:
- test-work-plan-close.sh Test 11: a failure at a plan's close fixed in place by a polish lane with its own caps (now one fix task per command on its owner); a failure naming a member's file filed away from that member; a failure no member caused left with no one fixing it (plan-level fix plus bug report); a second task for a failure already being fixed; a flaky test kept as it is; a hang treated apart; a failure looping round after round (research task after round 10, distinct status 3).
- test-human-test.sh section 4 and test-promote.sh Test 8: the human test's failures and `--reject` filed apart from every other failure, with their own wording and no round.
- test-proof.sh Test 8: a bug report left open in docs/bugs/ after its fix landed.

### Files changed
docs/sprintbias/scripts/signoff-lib.sh
docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/flaky-lib.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/ship.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/ship.md
docs/sprintbias/help/proof.md
docs/sprintbias/help/polish.md
docs/sprintbias/default.conf
docs/guides/command-matrix.md
docs/tests/test-work-plan-close.sh
docs/tests/test-human-test.sh
docs/tests/test-promote.sh
docs/tests/test-proof.sh
docs/tests/test-proof-command.sh
docs/tests/test-proof-command-lock.sh
docs/tests/test-polish-routing.sh
docs/tests/lib-proof-command.sh
CHANGELOG.md

### Decided
- Decided: the fix pass takes failures as `CMD HOW LINES` triples after `--plan`, `--owner` and `--among`, and an empty CMD is a person's report (the human test, `--reject`) that keeps its owner's **Tests**, because one signature serves every caller and the person's report path stays as it was.
- Decided: a person's report always gets its fix task, also after round 10, and its call still records a round, because the cap stops a machine loop and a person's report is no loop.
- Decided: the human test's `- fail:` lines file in one fix-pass call (one round), because one filing is one pass over the results.
- Decided: every fix task titled by the fix pass reads `Fix #<owner>: <what failed>` (`Fix plan N: …` with no owner), so a `--reject` fix task is now titled for the report's first line, was the original's title, because every fix task reads the same.
- Decided: an owner in doing/ (a flaky test at its own landing) is held on its fix like one in review/, because the flaky test is in its own **Tests** and the hold rule is one rule.
- Decided: a hang at `proof` files nothing and logs like any failure, because a failure at landing goes back to the worker (the harness's one fix), and "a command stopped at TEST_TIMEOUT is a failure like any other".
- Decided: a failure with no owner and no plan (polish of tasks in no plan) gets a standalone backlog/ fix task and its bug report, because fix if fixable is the rule.
- Decided: polish's flaky scripts go through the fix pass, one fix task per script, in place of one grouped `Flaky suite run:` bug, because the fix pass files one fix task per command; the rest of polish stays for #911.
- Decided: the fix pass runs under a lock (`docs/tmp/.sprint-fix-pass.lock`, the old flaky-bug lock's rules), because parallel landings flaking on one command must file one fix task.
- Decided: `_sb_suite_files` moved from polish-lib.sh into signoff-lib.sh, beside the owner lookup that reads it, so it outlives polish.
- Decided: `_sprintbias_write_field` (lib.sh) now writes a value with `\`, `&` or `|` as typed, because a failing test command as **Tests** carried those characters and came out empty; one escape line in #920's file, its part untouched.
- Decided: the breaker prompt's flaky-test line (lib.sh, #920's file) is out of scope, because changing it moves test-policy.sh, #920's test; #911 rewrites the breaker rule and sends its flaky tests through the fix pass.

### Edges found
- Round trips: a command with `&&`, quotes, `|`, `\` and `[x]*` as **Tests**: `_sprintbias_write_field` wrote **Tests**: none (fixed; test-proof-command.sh).
- Neighbors: a person's fix task appended under the human test's ## Test log moves `- fail:` lines added after it out of ## Results (test fixture placed them under ## Results).
- Many: two flaky scripts in one run now file two fix tasks; a later run notes each.
- Again and after: a stop after round 10 called twice notes the open research task, no second one.
- Empty: a failure line set with no text reads `(output not kept)`; a filing with no task template warns once and keeps the proof.

**Proof**: 2026-12-13 · bash docs/tests/test-work-plan-close.sh; bash docs/tests/test-human-test.sh; bash docs/tests/test-promote.sh; bash docs/tests/test-proof.sh · pass

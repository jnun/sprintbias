# Task 946: Every outside failure files a fix task whose Tests can run

**Feature**: none
**Created**: 2026-12-14
**Plan**: 73
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-promote-break.sh, bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

The breaker lists each failure outside its task as `- \`<repro command>\` — expected: …; actual: …`, and its instruction allows an inline probe (`bash -c '…'`). `sprintbias_break_route` in `signoff-lib.sh` copies that command into the fix task's **Tests** field. Two things go wrong. A command that holds a backtick is cut at its first backtick (#928's breaker line became the fix task #943 with **Tests** `bash -c 'grep -n "\`). And an inline probe is never a runnable **Tests** entry: `sprintbias_tests_entries` in `lib.sh` keeps only test scripts under the test roots and reads anything else as prose, so `ship` waits for a person and the plan's test task waits forever. Plan 72 stalled on exactly this until #943 was removed by hand.

## Done when (automated)

- [x] Goal (every outside failure becomes a fix task whose Tests can run): the breaker's ### Outside failures instruction in `lib.sh` asks for the existing test script that should catch the failure as the line's command, and for an inline probe, when it has one, in a fenced block under the line. The judgment (a failure is proven by a case in the existing test script for its area) lives once in `guides/test.md`, which the breaker already reads through its `sprintbias_policy test` line. `bash docs/tests/test-policy.sh`
- [x] Goal (Tests can run): `sprintbias_break_route` files the fix task with that script as its **Tests**, copies the fenced probe into the fix task's Problem as a fenced block, and its Done when reads: the script passes and holds a case for this failure. A case in `docs/tests/test-promote-break.sh` routes a line with a probe holding backticks and finds **Tests** equal to the script and the probe whole in Problem. `bash docs/tests/test-promote-break.sh`
- [x] Goal and antifragile (no plan stalls on a fix that can never pass): a line whose command is not a test script under the test roots is filed with its command in a fenced block in Problem and **Tests** left for the fix worker to name, and its Done when asks for a case in an existing test script. The same test file covers it. `bash docs/tests/test-promote-break.sh`
- [x] Antifragile: a second line naming the same script with another probe lands on the open fix task (the fix pass's one-task-per-command rule) and adds its probe whole, fenced, to that task's ## Test log, so no probe is lost; routing the file again files and adds nothing. A case in `docs/tests/test-promote-break.sh` routes two such lines, then re-routes. `bash docs/tests/test-promote-break.sh`

## Signoff (human)

## Notes

- Decided: the repro names an existing test script and the probe rides in a fenced block, because a fenced block holds any characters whole (CommonMark), **Tests** stays the one runnable form `ship` and the test task already read, and the fix extends an existing test (plan 71: no new test scripts).
- Decided: no new **Tests** syntax for inline commands, because `sprintbias_tests_entries` feeds ship, proof, validate and the test task, and one form there is clearer than two.
- `sprintbias_fix_pass` also writes the command in single backticks in the fix task's Problem, Done when and the plan's ## Fix pass log; with a script path as the command, those stay whole.
- Field case: #928's breaker line, filed as #943 and removed by hand on 2026-12-14.

## References

docs/sprintbias/scripts/signoff-lib.sh (sprintbias_break_route, sprintbias_fix_pass)
docs/sprintbias/lib.sh (the breaker's ### Outside failures instruction, sprintbias_tests_entries)
docs/tests/test-promote-break.sh (Test 5 routes outside failures)
https://spec.commonmark.org/0.31.2/#fenced-code-blocks

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/guides/test.md, docs/tests/test-promote-break.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/tests/test-policy.sh, docs/sprintbias/scripts/ship.sh
**Sources:** `docs/guides/running-tests.md` (how we prove work), `DOCUMENTATION.md` (product manual), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, the breaker prompt's wording; `CONTRIBUTING.md` → Making a change step 3, a `lib.sh` prompt fragment keeps its output contract and `sprintbias_policy` line, its judgment once in the phase guide (`test.md`); `docs/project.md` → ## Known edges, Bash 3.2 (build fixtures outside `$(…)`, run under `/bin/bash`).
**Terms:**
- None.
**Conflicts:**
- `_SB_OUTSIDE_AWK` in `signoff-lib.sh` drops every line inside a fence (so a fenced example never files a fix, Test 5's `F791` case), while this task puts the probe in a fence under its line → the router reads a fence that directly follows an outside-failure line as that line's probe; a fence with no line before it, or one outside ### Outside failures, still files nothing, and Test 5's fenced cases keep passing.
- `help/work.md` describes the breaker's outside failures without the probe form → it stays accurate (it names no command form); no change needed.
- The session rule keeps `test.md` as written (a needed change is a Doc follow-up), while this task's Done when puts the outside-failure judgment in `guides/test.md` → added as one new rule, no existing rule or Check: line touched; recorded as a Consequence under ### Decided.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `lib.sh:1019-1023`: the breaker prompt still asks for `` `<repro command>` `` and allows `bash -c '…'` inline.
- `signoff-lib.sh` `sprintbias_break_route`: takes the command with `` `\([^`]*\)` `` (cut at the first backtick), passes it as the fix pass CMD, so it becomes **Tests**; no fenced probe is read (`_SB_OUTSIDE_AWK` skips fences).
- `sprintbias_fix_pass`: one fix task per command via `_sprintbias_open_fix_for` (keyed on **Tests**), a repeat adds a ## Test log note; this is the dedupe the fourth outcome builds on.
- `guides/test.md`: no rule that an outside failure is proven by a case in the existing test script for its area.
- `test-promote-break.sh` Test 5: covers plain-script lines, marking → #N and fenced lines that must not file; no probe or backtick case.

### Remaining work
- `lib.sh` breaker ### Outside failures instruction: the line names the existing test script; an inline probe, when it has one, goes in a fenced block right under the line. Judgment line in `guides/test.md`, reached through the existing `sprintbias_policy test` line; `bash docs/tests/test-policy.sh` passes.
- `sprintbias_break_route`: read the fence after each line as its probe; a script under the test roots becomes **Tests**, the probe goes fenced into Problem, Done when reads "the script passes and holds a case for this failure".
- A non-script command: filed with the command fenced in Problem, **Tests** left for the fix worker, Done when asks for a case in an existing test script.
- A second line naming the same script with another probe: noted on the open fix task with its probe fenced in ## Test log; a re-route files and adds nothing.
- New cases in `docs/tests/test-promote-break.sh` for each of the above (probe holding backticks, non-script, two lines then re-route); Test 5's fenced cases stay green. Run under `/bin/bash`.
- One `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The breaker now names an existing test script for each outside failure with its probe fenced under the line, and the router files a fix task with that script as **Tests** and the probe whole (or, for a command that is no test script, the command fenced and **Tests** left to the fix worker).

Checks run (all under `/bin/bash`, Bash 3.2): `bash docs/tests/test-promote-break.sh` (42 passed), `bash docs/tests/test-policy.sh` (357 passed), `bash docs/tests/test-commands.sh` (all surfaced); neighbors that share the fix pass: `test-edge-cases-signoff.sh` (85), `test-promote.sh` (117), `test-human-test.sh` (207), `test-work-plan-close.sh` (129), `test-proof.sh` (199), all green.

New tests and what they guard:
- `test-promote-break.sh` Test 7: #943, a breaker command cut at its first backtick became a **Tests** that never runs. The script becomes **Tests**, and a probe holding backticks and a ``` run reaches Problem whole.
- Test 8: an inline probe used as **Tests** stalled plan 72. It is now filed fenced, with **Tests**: none and a Done when asking for a case.
- Test 9: one fix task per command dropped the second line's probe. The second probe lands whole in ## Test log, and a re-route adds nothing.
- `test-policy.sh`: the breaker line asks for `<test script>` and the fenced probe and no longer offers `bash -c`. `test.md` holds the judgment once.

### Decided
- Consequence: `guides/test.md` ## Proving work gains one rule (an outside failure is proven by a case in the existing test script for its area, and its probe travels fenced) that every breaker reads, was none, because the task's Done when asks for the judgment once in the phase guide (CONTRIBUTING.md step 3); it departs from "stay as written, each rule and its Check: line" in the session's governing-sources rule.
- Consequence: the breaker's ### Outside failures line reads `<test script>` (was `<repro command>`, with `bash -c '…'` allowed inline), and its probe goes in a fenced block under the line, because only a test script can be a fix task's **Tests**.
- Decided: the command is everything between the line's first backtick and the last backtick before its last `expected:`, because that keeps an old-form line with backticks inside (#928's) whole instead of cut, and plain lines read exactly as before.
- Decided: a probe is the fence on the next non-blank line after an outside-failure line, at any indent, closed by the matching fence (`sb_fence`), because breakers write it either flush or indented under the bullet; `_SB_OUTSIDE_AWK` now uses `sb_fence` too, so an indented fence or a longer fence holding ``` no longer reads its body as outside lines.
- Decided: the behavior sits behind one `--case` flag on `sprintbias_fix_pass`, set only by `sprintbias_break_route`, because the plan-close callers pass the project's whole-suite command (`npm test` and the like), which must stay their **Tests** even though it is no test script.
- Decided: in `--case` mode a script's fix keeps its flaky and hung Done when lines, and only a plain failure reads "passes and holds a case for this failure", because a flaky test's fix is to make it stable, not to add a case.
- Decided: every place the fix pass writes the command inline (Problem, Done when, ## Test log, the plan's ## Fix pass log, the bug report) uses a code span sized past its longest backtick run (`_sb_code_span`), and titles drop backticks, because a non-script command can now reach those spots with backticks inside.
- Decided: `sprintbias_file_fix_task` takes an optional `SPRINTBIAS_FIX_TESTS` (set and empty: no **Tests**), because the owner and plan paths would otherwise copy the owner's **Tests** onto a fix whose test the worker has yet to name.

### Edges found
- Round trips: a breaker line whose command holds a backtick (#928's `bash -c 'grep -n "`…`) was cut at the first backtick; now read whole.
- Malformed: a fence indented under a bullet was not seen as a fence by `_SB_OUTSIDE_AWK`, so an example line inside it could file a fix; fixed by using `sb_fence`.
- Malformed: a breaker command piping or chaining a test script (`bash docs/tests/x.sh | grep FAIL`) read as that script with arguments `| grep FAIL`, so it became **Tests** and the pipe reached the script as words; `_sb_is_test_script` now reads shell syntax as no test script, so it is filed fenced with **Tests** left for the fix worker (breaker).

### Files changed
docs/sprintbias/scripts/signoff-lib.sh
docs/sprintbias/lib.sh
docs/sprintbias/guides/test.md
docs/tests/test-promote-break.sh
docs/tests/test-policy.sh
CHANGELOG.md

**Proof**: 2026-12-14 · bash docs/tests/test-promote-break.sh; bash docs/tests/test-policy.sh · pass

### Rules checked
- An outside failure is proven by a case in its area's existing test script, probe fenced — pass (docs/sprintbias/guides/test.md:18, docs/sprintbias/lib.sh:1020)
- Each Done when line and **Tests** entry names the targeted test — pass (docs/tests/test-promote-break.sh:127)
- Each check fails when the behavior it proves breaks — fail, fixed: a pipeline passed as a test script; the new case fails with the guard removed (docs/sprintbias/scripts/signoff-lib.sh:773, docs/tests/test-promote-break.sh:161)
- Each test case names the real failure it guards — pass (docs/tests/test-promote-break.sh:139)
- A new test runs in seconds and drives one function — pass (docs/tests/test-promote-break.sh:107)
- A lib.sh prompt fragment keeps its output contract and `sprintbias_policy` line, judgment once in the phase guide — pass (docs/sprintbias/lib.sh:1008)
- Known edge Bash 3.2: touched scripts run under `/bin/bash` — pass (docs/tests/test-promote-break.sh:1)
- Shipped files carry no development references — pass (docs/sprintbias/guides/test.md:18)

**Breaker**: 16 cases tried · 1 fixed · 0 filed · $1.19

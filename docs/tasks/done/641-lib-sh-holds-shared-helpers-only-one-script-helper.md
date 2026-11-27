# Task 641: lib.sh holds shared helpers only: one-script helpers move to their script, the largest functions shrink

**Feature**: none
**Created**: 2026-11-19
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 633
**Dependents**: none
**Parent**: 633
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-lib-unused.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task 633's delete pass left `docs/sprintbias/lib.sh` at 7,965 lines, down from
8,220. That is 3%, and the target was 20%. Every function in it now has a shipped
caller, so what is left is live code. Some of it is not shared, though: 52
functions have exactly one caller, many of them in a single script. Other
functions are large enough that one rewrite would shrink them a lot. Every
script that sources lib.sh still loads all of it.


## Done when (automated)

- [x] `lib.sh` is 6,481 lines or fewer (20% under the 8,102-line baseline
  task 633 was written against; 8,031 when this task was reviewed), with the
  before and after counts (`wc -l docs/sprintbias/lib.sh`) recorded under
  `## Completed`.
- [x] A lib.sh function whose only callers sit in one script moves into that
  script (for example `sprintbias_plan_break_pass` and
  `sprintbias_plan_break_preview` to promote.sh, `sprintbias_plan_waves` to
  crew.sh, `sprintbias_scrub_template_scaffold` to work.sh,
  `sprintbias_accept_suggestions` to gate-lib.sh), and each move is listed
  under `## Completed`. A helper used only by the moved functions moves with
  them.
- [x] The largest functions (`sprintbias_file_fix_task`,
  `sprintbias_plan_shape` with `_sprintbias_shape_rows`,
  `sprintbias_accept_suggestions`, `sprintbias_declared_files`,
  `sprintbias_profile_check`) are each simplified or kept with a one-line
  reason under `## Completed`.
- [x] `bash docs/tests/test-lib-unused.sh` still passes, and so do the tests
  that call a moved or rewritten function directly:
  `bash docs/tests/test-promote-break.sh`,
  `bash docs/tests/test-open-questions.sh`,
  `bash docs/tests/test-scrub-scaffold.sh`,
  `bash docs/tests/test-plan-shape.sh`,
  `bash docs/tests/test-work-parallel.sh`, plus the test scripts for each
  other moved function's script (`grep -rlw <name> docs/tests`).
- [x] `./sprint.sh validate --commands` passes, and `bash -n` passes on
  lib.sh and every script that received a function.

## Signoff (human)

None — a machine proves everything.

## Notes

- Decided: the cut comes from moves of one-script helpers and real
  simplification, never from joining lines or dropping comments that explain
  a constraint (task 633's rule).
- Single-caller list as of 2026-11-19: run the caller count in
  test-lib-unused.sh's scan, or grep each name in docs/sprintbias and sprint.sh.
- Review count (2026-11-22): 74 lib.sh functions have outside callers in one
  script only, about 2,270 lines between them; the cut needs about 1,550, so
  moves plus the big-function rewrites reach the target. Count a name against
  setup.sh too (it uses `sprintbias_cfg`, `sprintbias_cfg_set`,
  `sprintbias_coerce_model`), which keeps those in lib.sh.
- Decided: the target stays the written 6,481 lines, because it is a fixed
  number a test can read; the baseline drifted (8,102 written, 8,220 at 633's
  start, 7,965 at its end, 8,031 now) and a moving baseline would make the
  goal unprovable.
- Decided: a script that is sourced by several scripts (gate-lib.sh) counts as
  one script, because the function still lives in one file next to its only
  callers.
- Decided: a test that sourced lib.sh to call a function that moved loads it
  from its new file by name after sourcing lib.sh (the
  `eval "$(sed -n '/^name() {/,/^}/p' script)"` form test-crew.sh:667 and
  test-work-parallel.sh already use), or sources the file when it is a
  sourced library like gate-lib.sh, because running the whole script would
  run its main flow.
- Decided: a function moved into a script keeps its name, because tests,
  Known edges and history name it; renaming is not part of the cut.

## References

docs/sprintbias/lib.sh
docs/tests/test-lib-unused.sh
docs/tasks/review/633-delete-pass-on-lib-sh-unused-functions-settings-an.md
docs/tests/test-crew.sh (line 667: loading one function from a script)

## Grounding

**Sources:** `CONTRIBUTING.md` (repo map: lib.sh and scripts ship via docs/sprintbias/, change steps), `docs/guides/running-tests.md` (test ladder, unit-script contract), `docs/sprintbias/help/_registry` (command catalog, checked by validate --commands; no command changes here).
**Standards:** `docs/sprintbias/guides/build.md` → the build rules for each change; `CLAUDE.md` → ## How we work (delete, then simplify) and ## Guiding principles (minimize context cost); task 633 → its Decided rule that the cut comes from real code, not joined lines or dropped constraint comments.
**Terms:**
- None.
**Conflicts:**
- Problem says 633 started at 8,220 lines, Done when measured from 8,102 → the absolute target 6,481 holds (see Notes Decided).
- Tests source lib.sh and call functions this task moves (test-promote-break.sh, test-open-questions.sh, test-scrub-scaffold.sh) → those tests load the function from its new file (see Notes Decided); behaviour and assertions stay the same.
- Known edges name lib.sh line numbers (lib.sh:706, lib.sh:710-712) → line references in ## Known edges go stale as lines move; that is history, not a source of truth, and stays as written.

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/scripts/profile.sh, docs/sprintbias/scripts/check-alignment.sh, docs/sprintbias/scripts/create-task.sh, docs/sprintbias/scripts/polish-judge.sh, (tests listed under ### Files changed), docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/plan-polish.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/status-task.sh, docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/chat-sprint.sh, docs/tests/test-promote-break.sh, docs/tests/test-open-questions.sh, docs/tests/test-scrub-scaffold.sh

## Questions

**Status: READY**

### Already complete
- Task 633 landed (review/, Proof line 2026-11-19): every lib.sh function has a shipped caller and `test-lib-unused.sh` guards that.
- None of this task's outcomes is in the code yet: lib.sh is 8,031 lines with 277 functions; `sprintbias_plan_break_pass` (lib.sh:3758), `sprintbias_plan_break_preview` (3952), `sprintbias_plan_waves` (5056), `sprintbias_scrub_template_scaffold` (140) and `sprintbias_accept_suggestions` (2807) all still live in lib.sh with callers in one script each.
- Largest bodies today: `sprintbias_file_fix_task` 224 lines (callers work.sh, polish.sh, promote.sh, so it stays shared), `sprintbias_plan_break_pass` 153, `sprintbias_plan_shape` 151, `sprintbias_declared_files` 135, `sprintbias_accept_suggestions` 129, `_sprintbias_shape_rows` 124, `sprintbias_profile_check` 109.

### Remaining work
- Move the one-script functions (74 candidates, about 2,270 lines) into their script, with helpers only they use, until lib.sh is 6,481 lines or fewer; list each move.
- Simplify or justify each of the five named large functions.
- Point the tests that called a moved function through lib.sh at its new file.
- Record before/after counts, run the Done when tests, validate --commands and `bash -n`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: lib.sh now holds shared helpers only: 50 functions whose callers sit in one script moved into that script (or into gate-lib.sh, which all their callers load), and the plan-shape awk lost its redundant cycle prunes and keyword lists. lib.sh went from 8,037 to 6,432 lines.

Line count (`wc -l docs/sprintbias/lib.sh`): before 8,037, after 6,432 (target 6,481).

Tests run: `bash docs/tests/test-lib-unused.sh`, `test-promote-break.sh`, `test-open-questions.sh`, `test-scrub-scaffold.sh`, `test-plan-shape.sh`, `test-work-parallel.sh`, every test that names a moved function (audit-excellence, consequences, dep-work, done-when, edge-cases, fast, finish-rule, grok-provider, human-test, live-progress, plan-board, plan-think-report, policy, profile, rules-checked), the plan-shape neighbors (five-steps, plan-lifecycle, person-only, promote-hold, status-feedback, learning-demos, ku19b-grok-stall), `test-work-resume.sh`, `./sprint.sh validate --commands`, `bash -n` on lib.sh and every script, and the full unit suite (`bash docs/tests/run-all.sh`): 75 of 76 scripts passed. The one failure, test-start-intake.sh, fails the same way with the original lib.sh and is filed as bug 8.

### Moves

Each moved body is byte-identical to its lib.sh original (checked with `declare -f`, before and after), and each keeps its name and comment.
- promote.sh: `sprintbias_plan_break_pass`, `sprintbias_plan_break_preview`, `sprintbias_plan_break_input`, `sprintbias_plan_break_fresh`, `sprintbias_plan_live_member`, `sprintbias_plan_live_line`, `_sprintbias_break_section`, `sprintbias_break_plan_rule`, `sprintbias_break_areas`, `sprintbias_plan_suite`, `sprintbias_suite_cmd`, `sprintbias_tree_fingerprint`, `sprintbias_failing_tests`, `sprintbias_member_hit`, `sprintbias_member_paths`, `sprintbias_lift_edges`, `sprintbias_add_known_edge`, `sprintbias_edge_text`, `sprintbias_held_fixes`, `sprintbias_defer_human_test`, `sprintbias_human_test_failures`, `sprintbias_human_test_file_failures`
- gate-lib.sh: `sprintbias_accept_suggestions`, `sprintbias_set_review_status`, `sprintbias_demote_open_questions`, `sprintbias_sweep_ready_open_questions`, `sprintbias_grounding_rule`, `sprintbias_grounding_missing`, `sprintbias_grounding_conflicts`, `sprintbias_done_when_testable`, `sprintbias_human_close`, `sprintbias_subagent_parallel_dispatch`, `sprintbias_fast_parallel`
- work.sh: `sprintbias_scrub_template_scaffold`, `sprintbias_doc_sync_rule`, `sprintbias_stream_last_step`
- crew.sh: `sprintbias_plan_waves`, `sprintbias_standards_rule`
- profile.sh: `sprintbias_policy_rules`, `sprintbias_rule_coverage`, `sprintbias_baseline_offer`
- chat-folder.sh: `sprintbias_run_bounded_dots`, `sprintbias_has_orcha`
- chat.sh: `sprintbias_checklist_line`
- check-alignment.sh: `task_feature`
- create-task.sh: `sprintbias_rule_check_open`
- plan-polish.sh: `sprintbias_excellence_rules`
- plan-think.sh: `sprintbias_change_snapshot`
- polish-judge.sh: `sprintbias_excellence_strip_section`
- polish.sh: `sprintbias_currency_block`

### Large functions

- `sprintbias_plan_shape`: simplified. Its cycle check ran two prune loops before a reachability walk. The walk alone finds every loop, so the prunes went (plans are tens of members).
- `_sprintbias_shape_rows`: simplified. The kind keywords are three regex alternations in place of 35 `has()` calls, and `has()` is gone. Same whole-word match on the normalized text.
- `sprintbias_file_fix_task`: kept, because each branch is one of its three filing modes (sent back, found broken after sign-off, unattributed plan fix), and all three are shared by work, polish and promote.
- `sprintbias_accept_suggestions`: kept (moved to gate-lib.sh), because its length is the three question shapes it reads, each pinned by test-open-questions.sh.
- `sprintbias_declared_files`: kept, because every branch is a path case a breaker found (braces, links, prose with slashes, line numbers), and it is already one awk.
- `sprintbias_profile_check`: kept, because it is six independent map checks in a row. Each one prints its own line, so there is nothing to merge.

### Decided

- Decided: a function whose callers all load gate-lib.sh (work, gate, loop, polish, plan-start, chat-folder, promote-to-sprint) moves to gate-lib.sh, because every caller already loads it and the ~45 other scripts that source lib.sh stop carrying it. This extends the Notes rule from "a sourced script counts as one script" to its loaders.
- Decided: work.sh loads gate-lib.sh right after lib.sh, not at its old spot past the argument parsing, because `sprintbias_fast_parallel` runs at top level before that spot. #649's session found the break mid-run.
- Decided: a function named in an AI prompt as `source docs/sprintbias/lib.sh && <fn>` stays in lib.sh (`sprintbias_ensure_reciprocal`, `sprintbias_rewrite_dep_id`, `sprintbias_plan_add_member`), because agents run those helpers by hand. No moved function appears in a prompt.
- Decided: a test that called a moved function loads it from its new file. A gate-lib.sh function gets `source .../gate-lib.sh`. A script function gets the `sed -n '/^name() {/,/^}/p'` eval, and test-promote-break.sh loads every `sprintbias_*` function in promote.sh that way. Inside `bash -c '…'` the sed range goes through a variable (`p="/^name() {/,/^}/p"`), because bash 3.2 misparses a brace range written inline in a nested double-quoted command substitution.
- Decided: promote.sh's unused wrappers `member_paths`, `member_hit` and `failing_tests` and their stale "live in lib.sh" comment are deleted, because nothing calls them.

### Edges found

- ordering: a moved function called at a script's top level before that script loads gate-lib.sh dies with "command not found" (work.sh, `sprintbias_fast_parallel`). Fixed by loading gate-lib.sh right after lib.sh.
- quoting: under bash 3.2, `bash -c 'eval "$(sed -n "/^f() {/,/^}/p" file)"'` loads nothing. The variable form works.

### Test log

- `bash docs/tests/run-all.sh`: test-start-intake.sh fails (`badpy: exits 0 (got 1 ...)`, `badpy: prompt names the folder`). It fails the same way in a copy with the original lib.sh. Filed as docs/bugs/8-test-start-intake-sh-badpy-case-fails-start-exits.md.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/profile.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/check-alignment.sh
docs/sprintbias/scripts/create-task.sh
docs/sprintbias/scripts/plan-polish.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/polish-judge.sh
docs/sprintbias/scripts/polish.sh
docs/tests/test-audit-excellence.sh
docs/tests/test-consequences.sh
docs/tests/test-dep-work.sh
docs/tests/test-edge-cases.sh
docs/tests/test-fast.sh
docs/tests/test-finish-rule.sh
docs/tests/test-grok-provider.sh
docs/tests/test-human-test.sh
docs/tests/test-live-progress.sh
docs/tests/test-plan-board.sh
docs/tests/test-plan-think-report.sh
docs/tests/test-policy.sh
docs/tests/test-profile.sh
docs/tests/test-promote-break.sh
docs/tests/test-rules-checked.sh
docs/tests/test-scrub-scaffold.sh

### Rules checked
- **lib.sh at or under 6,481 lines** — pass (`docs/sprintbias/lib.sh`: `wc -l` gives 6,432; before and after counts are under `## Completed`).
- **Each one-script function moves to its script** — pass. I checked all 50 listed names. Each is now defined only in its new file, and its callers are all that file or scripts that load it. That includes `sprintbias_plan_break_pass` and `sprintbias_plan_break_preview` (`scripts/promote.sh:337`, `:531`), `sprintbias_plan_waves` (`scripts/crew.sh:47`), `sprintbias_scrub_template_scaffold` (`scripts/work.sh:158`) and `sprintbias_accept_suggestions` (`scripts/gate-lib.sh:677`). lib.sh still names `sprintbias_grounding_rule`, `sprintbias_plan_waves` and `sprintbias_defer_human_test` at `lib.sh:547`, `:4917` and `:5231`, but only in comments.
- **gate-lib.sh functions reach every caller** — pass. Everything that calls one loads gate-lib.sh first: work.sh at line 10, plus gate.sh:54, loop.sh:73, polish.sh:35, chat-folder.sh:36, plan-start.sh:41 and promote-to-sprint.sh:18.
- **Each moved function is defined before it is called** — pass. In every receiving script, the definition comes before the first top-level call (for example `promote.sh` defines `sprintbias_held_fixes` at line 97 and first calls it at 808). Moving gate-lib.sh to `work.sh:10` covers the top-level `sprintbias_fast_parallel` call at `work.sh:135`. gate-lib.sh's only top-level code sets two variables, so loading it earlier changes nothing.
- **Helpers that prompts tell agents to run stay in lib.sh** — pass. `chat-sprint.sh:160,179,413` and `chat-folder.sh:294` name only `sprintbias_rewrite_dep_id`, `sprintbias_ensure_reciprocal` and `sprintbias_plan_add_member`, and all three are still in lib.sh. No moved function is exported with `export -f`.
- **Large functions simplified or kept with a reason** — pass. `_sprintbias_shape_rows` uses ` (w1|w2?) ` alternations, which match exactly what the old space-bounded `has()` calls matched. `sprintbias_plan_shape` now finds cycles with the reachability walk alone. It still gives the same result, because `out[]` only links members inside the plan (`lib.sh`, about 7 lines above the "Cycles:" comment, `if (!inplan[x] ...) continue`). The other four large functions each have a one-line reason under `## Completed`.
- **No cut by joining lines or dropping constraint comments (task 633's rule)** — pass. The cut comes from moved function bodies, the removed prune loops and the deleted `has()`. Comments moved with their functions.
- **Moved functions keep their names** — pass (the grep above found every original name).
- **Named tests pass** — pass. I ran each of these just now and all passed: `test-lib-unused`, `test-promote-break`, `test-open-questions`, `test-scrub-scaffold`, `test-plan-shape` and `test-work-parallel`, plus the neighbor tests `test-crew`, `test-profile`, `test-human-test` and `test-fast`.
- **`validate --commands` and `bash -n`** — pass. Validate reports "Every command is fully surfaced." `bash -n` is clean on lib.sh, gate-lib.sh and all 12 other receiving scripts.
- **Sources of truth unchanged** — pass. The Known edges entry at `docs/project.md:128` that mentions lib.sh is a history note and stays as written, as the task's Grounding says.

**Proof**: 2026-11-22 · bash docs/tests/test-lib-unused.sh && bash docs/tests/test-promote-break.sh && bash docs/tests/test-open-questions.sh && bash docs/tests/test-scrub-scaffold.sh && bash docs/tests/test-plan-shape.sh && bash docs/tests/test-work-parallel.sh · pass

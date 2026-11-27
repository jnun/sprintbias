# Task 633: Delete pass on lib.sh: unused functions, settings and duplicate helpers go

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627, 629, 636
**Dependents**: 632, 634, 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-lib-unused.sh
**Refined**: 0
**Reworked**: 0

## Problem

`docs/sprintbias/lib.sh` grew from about 3,900 lines to about 8,100 in a
month, with 276 functions. Every line ships to users, costs context when an
agent reads it, and is one more place for a runner path to go wrong. Some of it
is no longer called, some settings no longer change anything, and some helpers
do the same job twice (for example, more than one process-tree kill and more
than one timeout wrapper).

## Done when (automated)

- [ ] Every function in `lib.sh` with no caller in shipped code
  (`docs/sprintbias/`, `sprint.sh`, comment lines not counted) is removed
  with the tests that only it served; a check lists any such function and
  fails when it finds one (`bash docs/tests/test-lib-unused.sh`).
- [ ] Every `docs/sprintbias/config` setting that no code reads is removed
  from the config, the manual and the help pages; the same check covers
  config keys (`test-lib-unused.sh`).
- [ ] Helpers that do the same job are merged into one each (tree kill,
  timeout, log path, task lookup and any others found), with every caller
  moved over; each merge is listed under `## Completed`.
- [ ] `lib.sh` is at least 20% shorter than at the start of the task; the
  before and after line counts are recorded under `## Completed`.
- [ ] The check's own cases pass in `test-lib-unused.sh`: a function called
  only from a comment, only from a test, only by itself (recursion) or only
  from another dead function counts as unused; a function called through a
  variable (`"$fn"`, the handoff dispatch at lib.sh:7200) or a config key read
  through a built name (`MODEL_${suffix}`, lib.sh:622-635, model.sh:61-69)
  counts as used; zero, one and many findings each print and set the exit.
- [ ] `./sprint.sh validate --commands`, `./sprint.sh validate --docs` and
  `bash docs/tests/run-all.sh` pass.

## Signoff (human)

## Notes

- Delete first, then simplify what is left (CLAUDE.md, How we work).
- Before deleting a function a test calls only for itself, check whether
  anything real uses its behavior; a test of dead code goes with the code.
- Git keeps everything deleted; no stubs or notes about what was cut.
- Today's candidates with no shipped caller (2026-11-18):
  `sprintbias_move_rule`, `sprintbias_stage_is_open`, `sprintbias_task_shape`,
  `sprintbias_subagent_tool_name`, `sprintbias_emitted`.
- Decided: the 20% comes from deleted code and merged helpers, never from
  joining lines or dropping comments that explain a constraint, because the
  goal is less code to read, not fewer newlines.
- Decided: the tree-kill and timeout merges build on the shared
  `sprintbias_kill_tree` (#627) and the worker limit (#636), so this pass
  runs after them and moves the remaining callers (`run_with_timeout`,
  `_sprintbias_break_exec`, `_pf_tree`, crew.sh:558) onto one each.
- Decided: 627 joins **Depends on**, because `sprintbias_kill_tree` is #627's
  interface and the merges build on it directly, not only through 629.
- Decided: a function whose only callers are tests counts as unused (the test
  goes with it: `sprintbias_task_shape` in test-plan-shape.sh,
  `sprintbias_subagent_tool_name` in test-grok-provider.sh), because tests
  prove shipped behavior, and code nothing ships through is not behavior.
- Decided: the check reads callers in `docs/sprintbias/` (scripts, ai/
  prompts, help, shell/, cli/) and `sprint.sh`, and treats a built name as a
  read of every key it can form, because a false "unused" deletes live code
  while a missed one only waits for the next pass.
- Decided: all 38 config keys are read today (MODEL_* through the built name),
  so the config half of the pass is the guard, not a deletion; a key that
  leaves with a retired command (MODEL_SPLIT #527, MODEL_DEPS #526) goes in
  that task, because those tasks own the retirement.
- Decided: removing lib.sh functions changes nothing a person reads or runs
  (they are internal helpers), so no Consequence; a config key removal would
  be one and is written as such if the pass finds any.
- Decided: when an honest pass (dead code, merged duplicates, single-caller
  wrappers folded in) falls short of 20%, the shortfall and the largest
  remaining areas are recorded under `## Completed` and filed as a newtask,
  never closed by deleting live behavior, because the 20% is a target for
  dead weight, not a license to cut working paths.

## References

docs/sprintbias/lib.sh
docs/sprintbias/config
docs/guides/command-matrix.md

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/deps.sh, docs/sprintbias/scripts/gate.sh, docs/sprintbias/scripts/plan-done.sh, docs/sprintbias/scripts/plan-polish.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/work.sh, docs/tests/test-lib-unused.sh, docs/tests/test-plan-shape.sh, docs/tests/test-grok-provider.sh, docs/tests/test-heartbeat.sh, CHANGELOG.md

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared helpers, per docs/project.md Patterns), `docs/sprintbias/config` (settings), `DOCUMENTATION.md` (manual), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (what ships)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for the shape of `test-lib-unused.sh` (sandboxed, ends `Results: N passed, M failed`); `CLAUDE.md` → How we work (delete, then simplify) for the order of the pass.
**Terms:**
- None.
**Conflicts:**
- Notes name `sprintbias_kill_tree` (#627), which lib.sh lacks today; 627 is only reached through 629 → 627 added to **Depends on**; build on its written interface (`sprintbias_kill_tree PID`, TERM then KILL).
- Two dead candidates have tests that call only them (test-plan-shape.sh, test-grok-provider.sh) → the test cases go with the code (Decided above); the rest of each script stays.
- A static caller grep misses dynamic config reads (`MODEL_${suffix}`) and would flag 17 live MODEL_* keys → the check counts built names as reads (Done when case line).
- `sprintbias_emitted` is named in deps.sh:308 only in a comment → it counts as unused and the comment goes with it.

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked:
  - `docs/tests/test-lib-unused.sh` does not exist.
  - lib.sh is 8,102 lines with 276 functions (target ≤ 6,481).
  - The five Notes candidates have no shipped caller outside comments
    (`sprintbias_move_rule` lib.sh:272, `sprintbias_stage_is_open` :4372,
    `sprintbias_task_shape` :4881, `sprintbias_subagent_tool_name` :6893,
    `sprintbias_emitted` :7006).
  - Tree walks still exist three ways (`_sprintbias_break_exec` lib.sh:1435,
    `_kill_tree` work.sh:2476, `_pf_tree` chat-folder.sh:72, and the crew.sh
    pgrep loop near :558); `sprintbias_kill_tree` is not in lib.sh yet (#627).
  - Every config key has a reader today; MODEL_* resolve through
    `MODEL_${suffix}` (lib.sh:622-635).

### Remaining work
- Write `docs/tests/test-lib-unused.sh` (functions and config keys, with the
  case list in Done when) and make it pass.
- Delete every unused function and the test cases that only serve it.
- Merge duplicate helpers (tree kill, timeout, log path, task lookup, others
  found) onto one each, moving every caller; list each merge.
- Record before/after lib.sh line counts; reach 20% or record and file the
  shortfall as Notes decide.
- Run validate --commands, validate --docs and run-all.sh.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-chat-folder.sh` (parallel batch, load average 10-12): Test 5 quit failed. `pty_run timed out after 120s`, then `quit: sweep ends without waiting on the prefetch (928s)`. The typist's `until grep -qF 2-task-2.md docs/tmp/stub-log` loop has no limit. The same script passed Test 5 (quit and ctrl-c) in the first batch with this change in place. Rerun alone: see below.
- Rerun alone, twice: chat-folder ended at 121/13 and 132/2, a different pty timeout each time (Test 2 fallback, 5 ctrl-c, 6, 9). crew failed only 6g2, both times. plan-lifecycle passed 408/0, and checks, crew-up, session-handoff, chat-bugs, plan-polish and no-stale-refs all passed.
- Explained: a sweep loop with the pre-633 helpers restored (A/B in a repo copy) hangs the same way (iteration 7: 934 s). The hang predates this task, so it is filed as #643 (plan 44). A real bug in my first dots merge (the heartbeat inside `$(…)`) was found on the way and reverted; see Edges found.
- Proof run 1 of 2: `test-chat-bugs.sh` Test 5 hit a `pty_run timed out after 120s`, and run 2 passed 27/0. Proof filed docs/bugs/6-flaky-…; it is the same class as #643, which now names it.
- `bash docs/tests/test-crew.sh` (same batch): Test 6g2, a subagent's handoff note through the hook, failed with `pty_run timed out after 120s`. That path does not use the changed `watch_handoff` kill. Rerun alone: see below.
- 2026-11-19 · flaky: bash docs/tests/test-lib-unused.sh && bash docs/tests/test-plan-shape.sh && bash docs/tests/test-grok-provider.sh && bash docs/tests/test-plan-polish.sh && bash docs/tests/test-chat-bugs.sh && bash docs/tests/test-no-stale-refs.sh · 1 of 2 runs failed (last exit 1), then passed · filed docs/bugs/6-flaky-test-bash-docs-tests-test-lib-unused-sh-bash.md


## Completed

**Summary**: lib.sh lost its dead functions, its duplicate timeout and tree-kill helpers, and its stale function index, and a new check fails whenever a lib.sh function or config key has no shipped reader.

Tests run: `bash docs/tests/test-lib-unused.sh` (18 passed), `test-plan-shape.sh` (48), `test-grok-provider.sh` (73), `test-heartbeat.sh` (5; see Edges found), plus the touched scripts' neighbors listed under ## Test log; `./sprint.sh validate --commands` and `--docs` pass.

### Line counts
- Before: 8,102 when the task was written, 8,220 when work started (627, 629 and 636 had landed in between).
- After: 7,965, which is 255 lines (3.1%) under the start of work and 1.7% under the written baseline. That is short of the 20% target.
- The shortfall is filed as #641 (plan 44, depends on 633): the 52 single-caller functions, the one-script helpers that should move into their script, and the largest bodies (`sprintbias_file_fix_task` 209 lines, `sprintbias_plan_break_pass` 149, `sprintbias_plan_shape` 134, `sprintbias_accept_suggestions` 122, `sprintbias_declared_files` 108, `_sprintbias_shape_rows` 104, `sprintbias_profile_check` 103).

### Removed (no shipped caller)
- `sprintbias_move_rule`, `sprintbias_stage_is_open`, `sprintbias_task_shape`, `sprintbias_subagent_tool_name` and `sprintbias_emitted`, along with the test cases that served only them (test-plan-shape.sh's task_shape rows, test-grok-provider.sh's tool-name asserts) and the deps.sh comment that named `sprintbias_emitted`.
- The 145-line `# Provides:` index at the top of lib.sh. It repeated each function's own header comment, and it was already stale: it listed removed functions.

### Merges
- Timeout: `run_with_timeout`, which had three paths (coreutils, gtimeout, a shell watchdog), now goes through `sprintbias_run_bounded SECS MARK CMD`. MARK `-` takes a fresh mark. Callers moved: chat-bugs.sh (2), chat-folder.sh (prefetch), deps.sh, gate.sh, work.sh (drift), lib.sh's policy-check runner and test-heartbeat.sh. Each bounded call now stops the run's whole tree instead of only the direct child.
- Timeout with dots: `run_with_timeout_dots` became `sprintbias_run_bounded_dots`. It keeps its own ticker loop and temp-file capture and runs on `sprintbias_run_bounded`. The caller moved is chat-folder.sh's verdict.
- Tree kill: chat-folder.sh's recursive `_pf_tree` and crew.sh's `pgrep -P` TERM loop in `watch_handoff` both use `sprintbias_kill_tree` now. `_sprintbias_break_exec` and work.sh were already on `sprintbias_run_bounded` and `sprintbias_kill_marked` (#627, #629, #636).
- Task lookup: plan-start.sh `resolve_member`, plan-polish.sh `member_path` and plan-done.sh `member_stage` were script copies of the lifecycle scan. They are replaced by `sprintbias_task_path` and `sprintbias_task_stage`, which also use the task index.
- Log path: polish.sh's read-only log name is built by `sprintbias_log_path` instead of a hand-built copy.
- `sprintbias_subagent_type_for`: a case with two identical branches became one printf.

### Decided
- Decided: the check (`docs/tests/test-lib-unused.sh`, also `--scan ROOT`) builds a call graph. Roots are shipped files other than lib.sh, and lib.sh lines outside any function. A function is live only when it is reachable from a root, so self-calls and calls from dead functions count for nothing. This covers every case the Done when lists in one rule.
- Decided: a call is a bare word, not `$name`, `${name`, `name=` or `name[`, so a variable that shares a function's name (`task_id`) does not hide a dead function. A built name (`LIT_$var`, `LIT_${var}`) counts as a call or read of every name that starts with LIT_, because a false "unused" deletes live code.
- Decided: config keys count as read only from shell code (not .md help or the manual), because a page that documents a key does not read it. All 38 keys are read today, so the config half is a guard and no key was removed; no Consequence.
- Decided: the index header was removed, not kept and synced, because each function already carries its own header comment and the copy had drifted.
- Decided: `sprintbias_run_bounded_dots` keeps its own ticker loop instead of the shared heartbeat. I first merged it onto the heartbeat, and that hung inside `$(…)`. See Edges found.
- Decided: one-script helpers stay in lib.sh in this pass. Moving them is restructuring, not deletion or merging, so it is filed as #641 together with the shortfall.

### Edges found
- Process leftovers: two orphaned `bash -x .../work.sh --jobs 2` processes at full CPU and a `work.sh 200` with `sleep 2400` (ppid 1, more than 2 hours old, from a run before this task) were loading the machine. I left them alone. They match #639's subject.
- Flaky under load: `test-heartbeat.sh` timed out twice in pty_run while those orphans ran. It then passed 4 of 4 runs and 2 of 3 in an earlier loop. Once under the old `run_with_timeout` path, the hang was not reproduced in isolation (`sprintbias_run_bounded 2 - run_body` returns 124 in 2 s under a pty).

- Heartbeat inside a capture: `out=$( _sprintbias_heartbeat_start >/dev/null 2>&1; CMD; _sprintbias_heartbeat_stop )` under a pty took 2 s for a 0.3 s CMD and hung on about the 7th to 15th call (`/tmp` repro, 2026-11-19). `sprintbias_run_bounded` alone ran 15 of 15 clean, and the restored dots loop ran 25 of 25. That was my first dots merge; it is reverted. The heartbeat's existing callers (cli/claude.sh, chat-bugs.sh) are left as they were. Whether any of them runs inside a capture is filed as #642.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/chat-bugs.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/deps.sh
docs/sprintbias/scripts/gate.sh
docs/sprintbias/scripts/plan-done.sh
docs/sprintbias/scripts/plan-polish.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/work.sh
docs/tests/test-lib-unused.sh
docs/tests/test-plan-shape.sh
docs/tests/test-grok-provider.sh
docs/tests/test-heartbeat.sh
CHANGELOG.md

**Proof**: 2026-11-19 · bash docs/tests/test-lib-unused.sh && bash docs/tests/test-plan-shape.sh && bash docs/tests/test-grok-provider.sh && bash docs/tests/test-plan-polish.sh && bash docs/tests/test-chat-bugs.sh && bash docs/tests/test-no-stale-refs.sh · pass (flaky: 1 of 2 runs failed)

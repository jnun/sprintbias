# Task 633: Delete pass on lib.sh: unused functions, settings and duplicate helpers go

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 629, 636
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
- [ ] `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass.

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

## References

docs/sprintbias/lib.sh
docs/sprintbias/config
docs/guides/command-matrix.md

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/config, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/crew.sh, docs/tests/test-lib-unused.sh, DOCUMENTATION.md, docs/sprintbias/help/

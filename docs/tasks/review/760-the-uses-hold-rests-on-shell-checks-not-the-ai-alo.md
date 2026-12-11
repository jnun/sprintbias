# Task 760: the uses hold rests on shell checks, not the AI alone

**Feature**: none
**Created**: 2026-12-02
**Plan**: 52
**From plan**: none
**Depends on**: #757
**Dependents**: 785, 774
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh, docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

#757's hold reads the **Uses:** line, which an AI writes from one sentence of instruction in the readiness check. If the line is missing, or misses a file, two tasks that interact run side by side and nothing catches it until tests fail. The hold should also rest on what the shell can check, so it holds even when the AI misses the instruction.

## Done when (automated)

- [x] `sprintbias_grounding_missing` counts a READY task with no **Touching:** line or no **Uses:** line (`none` counts as present) as missing grounding: the readiness check gets its one resume, and when the line is still missing a warning names the task and the verdict stands. `bash docs/tests/test-policy.sh`
- [x] A task also counts as using a file another queued or running task changes when one of its own **Tests** scripts names that file by path or file name (plain text match, the script only); the wait line reads the same as a **Uses:** hold. `bash docs/tests/test-work-parallel.sh`
- [x] A Tests path that is missing or a folder is skipped, and a task with no Touching, Uses or Tests behaves as today. `bash docs/tests/test-work-parallel.sh`
- [x] `help/work.md` names the Tests-script check in its Parallel paragraph and stays under its word cap; `CHANGELOG.md` has a Fixed bullet. `bash docs/tests/test-policy.sh`, `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: the rule never rests on the AI alone, because instruction-following is the weak link; the shell checks what it can see in files.
- Decided: only the task's own Tests scripts are read, not its Touching files or an import graph, because the case that breaks runs is a test script that loads a shared file (`lib.sh`), and every wider read adds false holds and code for little gain.
- Decided: a match by bare file name counts (`lib.sh` in a test script holds against `docs/sprintbias/lib.sh`), because a false hold costs only a wait, never a broken run.
- Decided: a Tests-script match feeds the same `uses` reason `_overlaps_running` already prints, because one wait line reads clearer than two.
- `work.sh` sits a few lines under its 2750-line cap; the helper goes in `lib.sh` beside `sprintbias_files_overlap`, and `work.sh` changes only where `_uses_files` is read.

## References

docs/tasks/done/757-work-keeps-a-task-apart-from-one-changing-a-file-i.md
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh

## Grounding

**Touching:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/tests/test-policy.sh, docs/tests/test-work-parallel.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/gate-to-next.sh, docs/tests/lib-plan-lifecycle.sh
**Sources:** `DOCUMENTATION.md` (rule 8: the Touching and Uses lines and the hold), `docs/sprintbias/help/_registry` (the work command; no new command or flag), `docs/guides/running-tests.md` (the unit-script contract the two tests keep)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding (the Touching and Uses lines a READY task carries); `docs/sprintbias/guides/test.md` → ## Edge cases (one check per case: no lines, `none`, missing file, folder path)
**Terms:**
- None.
**Conflicts:**
- None found.

## Questions

**Status: READY**

### Already complete
- `sprintbias_grounding_missing` (gate-lib.sh) checks Sources, Standards, Terms and Conflicts, and the gate already gives one resume and then warns; only the two keys are missing.
- `_overlaps_running` (work.sh) already holds on shares, uses and changes, reading `_uses_files` → `sprintbias_declared_files FILE uses` and `sprintbias_files_overlap` (lib.sh); a task with neither line is skipped.
- `sprintbias_task_tests` (lib.sh) is the one reader of a task's Tests.

### Remaining work
- Require `**Touching:**` and `**Uses:**` in `sprintbias_grounding_missing`, with test-policy.sh cases for missing, present and `none`.
- Add a lib.sh helper that, given a task file and a list of changed paths, prints the paths its Tests scripts name; `_overlaps_running` (and `_rank_tasks`' used count) read it beside `_uses_files`. test-work-parallel.sh cases: a Tests script naming the file holds, a bare file name holds, a missing or folder path is skipped, no lines behaves as today.
- A few words in help/work.md's Parallel paragraph; a Fixed bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The parallel hold now also reads each task's own Tests scripts for files another task changes, and the readiness check requires the Touching and Uses lines.

Tests run: `bash docs/tests/test-policy.sh` (257 pass; 1 fail outside this task, below), `bash docs/tests/test-work-parallel.sh` (218 pass), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`.

### Decided
- Decided: fixed CHANGELOG.md ### Fixed lost the stray blank line inside its bullet list, because it split one section's bullets into two lists
- Decided: the helper is `sprintbias_tests_use FILE PATHS` in lib.sh, shaped like `sprintbias_files_overlap` (0 and the first path on a match), because `_overlaps_running` reads both the same way.
- Decided: a file name matches as a whole word (`grep -wF`), so `homework.sh` does not name `work.sh`; a folder path matches by its full path, because a folder's last segment alone (`tests`) would match nearly every script.
- Decided: the check runs both ways: a queued task's script naming a running task's file reads `uses`, a running task's script naming a queued task's file reads `changes`; `_rank_tasks` counts a script match as a use, so the task whose file a script names launches first.
- Decided: the gate's one resume prompt gains one line saying what Touching and Uses name, because the resume AI is told only the missing keys and `sprintbias_grounding_rule` does not describe them.
- Decided: `**Touching**:`, list form and a bulleted bold line count as present, matching what `sprintbias_declared_files` reads.
- Decided: fixed `sprintbias_tests_use` reads its Tests entries through a here-doc, not `< <(…)`, and takes them pre-read as a third argument from `_rank_tasks`, because bash 3.2 leaked one fd per call, so past ~11 queued tasks every **Depends on** read came back empty (a 24-task chain ranked `100:11`), and re-reading Tests per pair took ~7 s; `bash docs/tests/test-dep-work.sh`.
- Decided: fixed the `_vetted_shape` fixture in test-plan-lifecycle.sh carries **Touching:** and **Uses:**, because this task made both required in ## Grounding, so the gate ran a grounding repair session and the stub log read `gate work work`; `bash docs/tests/test-plan-lifecycle.sh`.

### Edges found
- name collision: a script naming `homework.sh` no longer counts as naming `work.sh` (word match).
- folder in changed list: `docs/tests/` matches by full path only.
- missing Tests file, folder as Tests, no Tests: skipped; covered in test-work-parallel.sh 2c.

### Overlap
- `help/*.md + _registry at most 11000 words` fails at 11072 from other in-flight help edits (help/ship.md, help/status.md from #772 and others); this task's help/work.md change is word-neutral (1060 before and after).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/help/work.md
- docs/tests/test-policy.sh
- docs/tests/test-work-parallel.sh
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-work-parallel.sh · pass

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed

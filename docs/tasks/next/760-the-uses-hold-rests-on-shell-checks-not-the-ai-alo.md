# Task 760: the uses hold rests on shell checks, not the AI alone

**Feature**: none
**Created**: 2026-12-02
**Plan**: none
**From plan**: none
**Depends on**: #757
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh, docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

#757's hold reads the **Uses:** line, which an AI writes from one sentence of instruction in the readiness check. If the line is missing, or misses a file, two tasks that interact run side by side and nothing catches it until tests fail. The hold should rest on what the shell can check too, so it holds even when the instruction is missed.

## Done when (automated)

- [ ] `sprintbias_grounding_missing` counts a READY task with no **Touching:** line or no **Uses:** line (`none` counts as present) as missing grounding: the readiness check gets its one resume, and when the line is still missing a warning names the task and the verdict stands. `bash docs/tests/test-policy.sh`
- [ ] A task also counts as using a file another queued or running task changes when one of its own Touching files or its **Tests** scripts names that file by path or file name (one level, plain text match); the wait line says so. `bash docs/tests/test-work-parallel.sh`
- [ ] A task with no Touching or Uses line behaves as today. `bash docs/tests/test-work-parallel.sh`
- [ ] `help/work.md` names the check in a line; `CHANGELOG.md` has a Fixed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: the rule never rests on the AI alone, because instruction-following is the weak link; the shell checks what it can see in files.
- Decided: one level, not a full import graph, because a graph per language costs much and holds falsely; one level catches the common case (a test script that sources lib.sh).
- Decided: the check leans toward holding, because a false hold costs only a wait, never a broken run.
- Decided: the text search reads only files that exist; a Touching path that is a folder or a file not yet written is skipped, because there is nothing to read.
- Decided: a match by bare file name counts (`lib.sh` in a test script holds against `docs/sprintbias/lib.sh`), because a false hold costs only a wait.
- `work.sh` is near its 2750-line cap; helpers go in `lib.sh` beside `sprintbias_files_overlap`.

## References

docs/tasks/review/757-work-keeps-a-task-apart-from-one-changing-a-file-i.md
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
- `sprintbias_grounding_missing` (`docs/sprintbias/scripts/gate-lib.sh:674`) checks Sources, Standards, Terms and Conflicts, and the gate already gives one resume and then warns (`gate-lib.sh:408-427`); only the two keys are missing.
- `_overlaps_running` (`docs/sprintbias/scripts/work.sh:2455`) already holds on shares, uses and changes, reading `sprintbias_declared_files` (`docs/sprintbias/lib.sh:3284`) and `sprintbias_files_overlap` (`lib.sh:3415`); a task with neither line is skipped, as Done when keeps.

### Remaining work
- Require `**Touching:**` and `**Uses:**` in `sprintbias_grounding_missing`, with a test-policy.sh case for missing, present and `none`.
- Add the one-level text-reference floor to the uses side of the hold, helpers in lib.sh, with test-work-parallel.sh cases: a Tests script naming the file holds, a Touching file naming it holds, a folder or missing path is skipped, no lines behaves as today.
- One line in help/work.md; a Fixed bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

<!-- sb:hint  Related docs or files, one path per line. -->

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

<!-- sb:hint
AI: task-writing guidance is in docs/sprintbias/ai/task-creation.md
-->

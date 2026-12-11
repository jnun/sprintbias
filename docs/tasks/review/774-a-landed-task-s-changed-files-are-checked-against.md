# Task 774: A landed task's changed files are checked against the files it declared

**Feature**: none
**Created**: 2026-12-02
**Plan**: 52
**From plan**: none
**Depends on**: 760, 778, 785
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh, docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

Parallel work stays conflict-free when each task changes only its declared files. A worker can change other files. A running task may own those files. The collision then shows up later as rework. Landing knows which files the task changed, so landing can catch this at once.

## Done when (automated)

- [x] At landing, after Proof and before Checks, `work` compares the paths under the task's `### Files changed` with its declared files (Touching, Uses and Tests; a declared folder or partial path covers what it holds, and shared files such as CHANGELOG.md never count). It prints one `Files` line naming every extra path, and the task still lands in review/. `bash docs/tests/test-work-landing.sh`
- [x] Every changed file declared prints one passing `Files` line; a Files changed list holding only shared files or the task's own file passes. `bash docs/tests/test-work-landing.sh`
- [x] When an extra path overlaps a file a running or landing task in the same run declares under Touching, the worker gets one repair round (the same resume `_post_land` uses for failing checks) whose nudge names the path and that task. The `Files` line after it names whatever overlap is left, and the task lands. `bash docs/tests/test-work-parallel.sh`
- [x] A task with no Touching, Uses or Tests, or with no `### Files changed` list, prints no `Files` line and lands as it does today. `bash docs/tests/test-work-landing.sh`
- [x] The Landing steps paragraph in `help/work.md` names the Files line and stays under its word cap; `CHANGELOG.md` has an Added bullet. `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`

## Signoff (human)

None — the suite proves it.

## Notes

- Decided: the changed files come from the task's `### Files changed` list, read through `sprintbias_declared_files FILE all` (F tags), because parallel workers share one checkout, so git cannot tell which task changed which file.
- Decided: overlap uses `sprintbias_paths_overlap`, the rule the file hold already uses, so the hold and this check agree on what one file means.
- Decided: one repair round, and the task lands with the leftover named, because the extra edit is already on disk where the other task sees it. A second round or a block adds wait without undoing the collision.
- Decided: the repair nudge tells the worker to keep its change to that file only when its Done when needs it, then add the file to its **Touching:** line, and otherwise to restore its own edits to that file, because both paths leave the declaration true for the next hold.
- Decided: "running task" means a task this run launched (STATE 1 or 3, the set `_overlaps_running` reads). Once #785 lands, a crew-held doing/ task counts the same way through whatever reader #785 adds.
- Consequence: a landing report gains a `Files` line (pass, or findings naming the extra paths), was none, because a worker's undeclared change otherwise shows up only later, as rework in a parallel task.

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/work.md
docs/sprintbias/guides/build.md
docs/tests/lib-work-stub.sh

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/tests/test-work-landing.sh, docs/tests/test-work-parallel.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-work-stub.sh, docs/tests/lib-work-pipeline.sh

**Sources:** `docs/sprintbias/help/_registry` (command catalog; work's help page), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/help/work.md` → **Landing steps** (one line per step: `✓|⚠|· <Step>: pass|findings|skipped — <detail>`, as `_step_line` prints it).
**Terms:**
- None.
**Conflicts:**
- The original Done when said "the existing repair round", but `_post_land` has repair rounds only for failing checks → reuse that same resume (`_run_task … repair`) with a files nudge, counted as one round.
- The Notes hint calls ### Files changed "after work only", so a worker can land without one → no list means no check, as today.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `_post_land` (`work.sh`) runs Proof, Checks (with up to 2 repair rounds via `_run_task … repair`) and Breaker; nothing reads ### Files changed at landing.
- `sprintbias_declared_files FILE all` (`lib.sh`) already returns ### Files changed paths tagged F, dropping shared files; `sprintbias_paths_overlap`/`sprintbias_files_overlap` already match paths for the file hold.
- `_overlaps_running` reads running tasks' Touching and Uses each time; the shared stub (`lib-work-stub.sh`, #778) writes `### Files changed` with `src/w-<id>.sh`.

### Remaining work
- A Files landing step between Proof and Checks that lists ### Files changed paths outside Touching, Uses and Tests, in one `_step_line`.
- One repair round, with a nudge, when an extra path overlaps a running or landing task's Touching; the line after it names what is left.
- Skip silently with no declared files or no Files changed list.
- Cases in test-work-landing.sh (pass, extras, shared-only, no list, no declarations) and test-work-parallel.sh (overlap with a running task triggers the repair round).
- help/work.md Landing steps paragraph and a CHANGELOG Added bullet.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `work` now runs a Files landing step between Proof and Checks that names each `### Files changed` path the task did not declare, and gives the worker one repair round when a running task declares that file.

Tests run: `bash docs/tests/test-work-landing.sh` (237 passed), `bash docs/tests/test-work-parallel.sh` (241 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`.

### Decided
- Decided: fixed the command-matrix landing path reads proof, files, checks, breaker, because it still omitted the new Files step
- Decided: fixed the command-matrix `work --no-break` row lists the Files step in the landing path (proof, files, checks, breaker), because it still read proof, checks, breaker; `bash docs/tests/test-commands.sh`.
- Decided: the step lives in `_files_step` (`work.sh`) with three helpers (`_files_extra`, `_files_held`, `_files_line`), because each piece runs twice (before and after the repair round).
- Decided: a batch member's peers in the same session never count as another running task, because one worker changes all their files.
- Decided: a crew-held doing/ task (its **Crew** names a live member, `sprintbias_crew_live`) counts as a running task, as Notes asked once #785 landed.
- Decided: the findings line marks a held path as `path (#N Touching)`, and the pass line reads `every changed file is declared`, because the person sees which task the overlap is with in one glance.
- Decided: fixed `work.sh` back under its 2750-line cap by moving the Files step, crew routing and the end-of-run reports into `scripts/work-lib.sh`, which `work.sh` sources, because the step took `work.sh` to 2892 lines; `bash docs/tests/test-policy.sh`.
- Consequence: a landing report gains a `Files` line (pass, or findings naming the extra paths), was none, because a worker's undeclared change otherwise shows up only later, as rework in a parallel task.

### Edges found
- Partial path: Touching `scripts/run.sh` covers a changed `tools/scripts/run.sh` (test 13 guards it).
- Self file: a Files changed list naming the task's own file passes, in doing/ or review/ (matched by file name).

### Tests added
- `test-work-landing.sh` Test 13 guards the Files line: its place between Proof and Checks, pass with folder and partial paths, extras named with the task still landing, shared and own file passing, and no line with no list or no declarations.
- `test-work-parallel.sh` s19 guards the repair round: it fires once when a running task declares the extra file, its nudge names the file and task, the line after it passes, and an extra no one declares gets no round.

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- docs/tests/test-work-landing.sh
- docs/tests/test-work-parallel.sh
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-work-landing.sh · pass

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed

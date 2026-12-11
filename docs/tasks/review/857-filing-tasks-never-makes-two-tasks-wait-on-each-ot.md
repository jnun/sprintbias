# Task 857: Filing tasks never makes two tasks wait on each other

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh, bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

A plan of 14 audit tasks that each file follow-up tasks ran one at a time on `--jobs 4`. Every audit's **Touching:** line names `docs/tasks/backlog/` (new follow-up tasks via `./sprint.sh newtask`) and its own task file, so the shared-file check (sprintbias_task_overlap, _overlaps_running in work.sh) reads the folder as overlapping every other task's file in backlog/ and holds all 13 behind the first. Filing through newtask is already safe in parallel (create-task.sh takes the lock), so the wait buys nothing and multiplies the run's time.

## Done when (automated)

- [x] A task folder named as the place new tasks go (`docs/tasks/backlog/`, any `docs/tasks/<folder>/`) and framework state (`docs/sprintbias.state`, `docs/sprintbias/DOC_STATE.md`) never make two tasks wait; `bash docs/tests/test-work-parallel.sh` runs three audit-shaped tasks that each declare `docs/tasks/backlog/` plus their own task file and sees all three launch together.
- [x] A task file is matched by its id, whatever folder the path names, and each running task holds its own file: a task that edits #N's file (for example adding Depends on links to #N) waits for #N's run, and only for it; `bash docs/tests/test-work-parallel.sh`.
- [x] A task's own file on its own **Touching:** line never holds it apart from another task that leaves that file alone; `bash docs/tests/test-work-parallel.sh` (the unit checks on `_declared_files`/`sprintbias_task_overlap`).
- [x] build.md ## Grounding has one Touching bullet saying new tasks are listed as `new tasks via ./sprint.sh newtask`, with no folder path; `bash docs/tests/test-policy.sh` asserts the line.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Field run: heavymetal plan 107, 14 audits, `⏸ #2534 waits: shares docs/tasks/backlog/… with running #2536` for all 13.
- Decided: build on the existing exemption in `sprintbias_declared_files` (the `shared` list `add()` drops, today `PARALLEL_SHARED_FILES`/CHANGELOG.md): add the framework-managed paths there, so work, crew (`sprintbias_doing_hold`) and the batcher all read the same rule, because one reader keeps the rule in one place.
- Decided: the exemption drops a bare task folder (`docs/tasks/<folder>` with or without the trailing slash) and the two state files; a task *file* inside a folder stays a real path, because editing another task's file is a real conflict.
- Decided: task files compare by id (`docs/tasks/*/N-*.md` → task N) and each task counts its own file as touched, because a task moves folders between filing and running, and #N's run is the one that rewrites #N's file.
- Decided: the Touching bullet goes in build.md ## Grounding and the gate prompt in gate-lib.sh stays as it is, because the judgment lives once in the phase guide (CONTRIBUTING.md, prompt fragments) and the prompt is under a word cap.
- Decided: these paths are always exempt, not a config key, because newtask's lock makes filing safe in every project; `PARALLEL_SHARED_FILES=none` keeps its meaning for user-listed files.

## References

docs/sprintbias/scripts/work.sh (_overlaps_running, _declared_files)
docs/sprintbias/lib.sh (sprintbias_task_overlap, sprintbias_paths_overlap)
docs/sprintbias/guides/build.md (## Grounding)
docs/sprintbias/scripts/create-task.sh (the lock newtask takes)
docs/sprintbias/help/work.md (PARALLEL_SHARED_FILES paragraph)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/guides/build.md, docs/sprintbias/help/work.md, docs/tests/test-work-parallel.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/create-task.sh
**Sources:** `docs/sprintbias/help/work.md` (what holds tasks apart, PARALLEL_SHARED_FILES), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (prompt fragments vs phase guides, changelog)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- The original Done when names build.md ## Grounding for the Touching rule, but today that rule lives only in the gate prompt (`gate-lib.sh`) and build.md ## Grounding has no Touching bullet → add one bullet to build.md; the prompt stays under its word cap.
- help/work.md says only `PARALLEL_SHARED_FILES` lists files all tasks share → add one sentence naming the always-exempt task folders and state files.

## Questions

**Status: READY**

### Already complete
- `sprintbias_declared_files` (lib.sh) already drops listed shared paths through `add()`'s `shared` list (CHANGELOG.md by default); `sprintbias_paths_overlap` treats a folder as holding its files, which is why `docs/tasks/backlog/` overlaps every backlog task file.
- `_overlaps_running` (work.sh) and `sprintbias_doing_hold` both go through `sprintbias_task_overlap`, so one change in the reader covers work and crew.
- build.md ## Grounding has no Touching bullet yet; the Touching rule sits only in the gate-lib.sh prompt.

### Remaining work
- Drop bare `docs/tasks/<folder>` paths and `docs/sprintbias.state`, `docs/sprintbias/DOC_STATE.md` in `sprintbias_declared_files`.
- Compare task files by id across folders, and count each task's own file as touched in `sprintbias_task_overlap`.
- Tests in test-work-parallel.sh: three audit-shaped tasks launch together; a task naming #N's file waits only on #N; own file alone holds nothing.
- build.md ## Grounding Touching bullet (`new tasks via ./sprint.sh newtask`), asserted in test-policy.sh; one sentence in help/work.md; one CHANGELOG.md bullet under ### Fixed.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The path reader drops task folders and the two state files, reads a task file as "task file #N" whatever its folder, and each task holds its own file, so audit tasks that file follow-ups run side by side and only a task editing #N's file waits for #N.

Tests run: `bash docs/tests/test-work-parallel.sh` (287 passed), `bash docs/tests/test-policy.sh` (284 passed, 3 failed: the chat prompt, help/work.md and help total word caps, over before this task from other in-flight edits and filed as #864 and #868; this task adds 6 words to help/work.md), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`.

New tests (test-work-parallel.sh section 2d) guard: three audit-shaped tasks (backlog folder, own file, state files) launch together; a task naming #254's file from another folder waits on #254 only, while a task with its own file runs alongside; the reader drops folders and state files, keeps the template, reads task files by id, and keeps real paths in all mode; the rule matches by id across folders and a task's own file holds nothing. test-policy.sh asserts the build.md Touching bullet.

### Decided
- Decided: fixed the suite failure in docs/tests/test-policy.sh, because the _sprintbias_map_listed comment in lib.sh ran 4 lines; it is now a 3-line contract.
- Decided: the id match lives in the reader (`sprintbias_declared_files`, Touching and Uses modes), not in a second helper, because one reader keeps the rule in one place for work, crew and the small-task batcher, and lib.sh sits at its 6,000-line cap; all mode (References, Files changed) keeps real paths, because the Files check compares changed files on disk.
- Decided: a held task file prints as `task file #N` in the wait line (`#255 waits: shares task file #254 with running #254`), because the folder in a Touching path goes stale once the task moves.
- Decided: each task's own id joins its Touching side inside `sprintbias_task_overlap`, so the reader stays a pure read of the file.
- Decided: only folder paths with no dot drop (`docs/tasks/backlog/`, `docs/tasks/next`, `docs/tasks/`); `docs/tasks/.TEMPLATE-task.md` stays a real path, because editing the template is a real conflict.
- Decided: build.md gained its Touching bullet as the task's Done when asks; this repo edits the framework guides as product source (CLAUDE.md).

### Edges found
- path forms: `docs/tasks/next` without slash, bare `docs/tasks/`, the template file inside the folder, a zero-padded task file name.
- shell: `sprintbias_id` fails on a non-numeric file name (test temp files); written as `! sprintbias_id … || …` so set -e callers keep going.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/guides/build.md
- docs/sprintbias/help/work.md
- docs/tests/test-work-parallel.sh
- docs/tests/test-policy.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-work-parallel.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed

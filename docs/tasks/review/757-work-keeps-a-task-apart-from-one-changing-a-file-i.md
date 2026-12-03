# Task 757: Work keeps a task apart from one changing a file it uses

**Feature**: none
**Created**: 2026-12-02
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: 760
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh docs/tests/test-work-pipeline.sh docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0

## Problem

`work` should run work smartly with no flag from the person. Today a parallel run (fast mode, or `--jobs N`) keeps tasks apart only when their **Touching:** lists name the same file. A task that only *uses* a file another task is changing still runs beside it in the same checkout. In plan 49, #747 edits `lib.sh` while every other task's tests load it, so those workers can build and test against a half-finished edit. The only safe answer today is knowing to pass `--steady`. Each task should also name the files it relies on without changing, and the run should keep it apart from any task changing one of them. That is how a reader/writer lock works: tasks that only read the same file still run side by side.

## Done when (automated)

- [x] The readiness check writes a `**Uses:** <paths>` line right after `**Touching:**` in a READY task's `## Grounding`. It names the few files outside Touching whose change would break this work: what the change or its tests load, call or run through, such as a shared library, config or the test harness. When there are none it writes `**Uses:** none`. The prompt keeps `test-policy.sh` under its word cap (`bash docs/tests/test-policy.sh`)
- [x] A parallel run holds a task while a running or landing task changes a file it uses, or uses a file it changes, as well as when both change the same file (today's rule). Tasks that only use the same file run side by side, and `PARALLEL_SHARED_FILES` still holds nothing apart (`bash docs/tests/test-work-parallel.sh`)
- [x] The wait line names the reason: `⏸ #13 waits: uses lib.sh, which running #12 changes`, or `⏸ #12 waits: changes lib.sh, which running #13 uses`. The shared-file line stays as it is (`bash docs/tests/test-work-parallel.sh`)
- [x] Among runnable tasks, one whose Touching files other queued tasks use launches first, so the tasks using them build and test on its landed change. Today's dependency ranking still comes first (`bash docs/tests/test-work-parallel.sh`)
- [x] A task with no `**Uses:**` line runs as it does today: older tasks need no migration (`bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-dep-work.sh`)
- [x] `DOCUMENTATION.md` (rule 8, Work alongside other agents) has an agent announce `**Uses:**` beside `**Touching:**` and keep both current. `help/work.md` (Parallel and fast) describes the new hold. `CHANGELOG.md` has a `### Changed` bullet (`bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`)

## Signoff (human)

## Notes

- Decided: the AI judges one task at a time (which files this work relies on) and the shell does every comparison between tasks, because reading code to know what a change loads or calls is what agents do well in any language, while consistent judgments across many separate sessions, symmetric ordering calls and exhaustive lists are what they do badly.
- Decided: the hold is symmetric (a task waits, no order is written), so no **Depends on** lines are added at run time and no dependency loop can form.
- Decided: no AI session runs at scheduling time. The readiness check already reads each task's code and writes its Touching line, so Uses costs no extra session, and the run stays deterministic and testable.
- Decided: errors fail safe. A file listed in Uses that isn't needed only makes a task wait; a missed one is caught by the worker's own tests and by polish's full suite at the end.
- Decided: Uses asks for "the few files whose change would break this work", not a full import list, because a short, decisive list is reliable from an agent and a long one serializes everything.
- Decided: `plan check`'s Overlap line and crew's disjoint-set split keep reading Touching only; the hold that matters is in the run.
- Consequence: a task carries a `**Uses:**` line in its `## Grounding` beside `**Touching:**`, was none, because the run needs to know what a task relies on, not only what it changes.
- Consequence: a parallel run now holds a task that uses a file another running task changes, was run side by side, because one checkout means a worker would test against a half-finished edit.

## References

- docs/sprintbias/scripts/gate-lib.sh ~246 (the Touching rule in the readiness check prompt)
- docs/sprintbias/lib.sh: `sprintbias_declared_files` ~3282 (the Touching reader), `sprintbias_shared_files_init` ~3269
- docs/sprintbias/scripts/work.sh: `_paths_overlap` / `_files_overlap` ~2180–2210, `_overlaps_running` ~2488, `_try_launch` ~2507 (the hold and its wait line), `_rank_tasks` ~668
- DOCUMENTATION.md rule 8 (~82); docs/sprintbias/help/work.md (Parallel and fast, ~73)
- docs/tests/test-work-parallel.sh sections 2–3; docs/tests/test-policy.sh (prompt word cap)

## Grounding

**Touching:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/tests/test-work-parallel.sh, docs/tests/test-policy.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/tests/lib-work-stub.sh, docs/tests/test-dep-work.sh
**Sources:** `DOCUMENTATION.md` (rule 8; Task fields), `docs/sprintbias/help/_registry` (command catalog; no new command or flag), `docs/guides/running-tests.md` (unit-script contract), `CLAUDE.md` (## Human-owned actions)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change; `docs/sprintbias/guides/test.md` → ## Edge cases (no Uses line, `none`, a shared file, a directory path, a task using what it also touches); `CONTRIBUTING.md` → Making a change, step 3 (prompt fragment: output contract plus a `sprintbias_policy` line; help, manual and changelog kept in step)
**Terms:**
- **Touching** — "Announce yours with one line in its `## Grounding`, full repo-relative paths (`**Touching:** src/auth/login.ts`)" (DOCUMENTATION.md rule 8)
**Conflicts:**
- None found.

## Questions

**Status: READY**

### Already complete
- Touching hold: `_overlaps_running` / `_try_launch` (`work.sh` ~2488–2525) keep tasks sharing a declared file apart; `test-work-parallel.sh` section 2.
- Path reading and overlap: `sprintbias_declared_files` (`lib.sh` ~3282) and `_paths_overlap` (`work.sh` ~2180) normalize paths and match directories; a Uses reader can share them.
- Launch ranking by transitive dependents: `_rank_tasks` (`work.sh` ~668).
- Nothing reads or writes a Uses line yet; the readiness check asks only for Touching.

### Remaining work
- One readiness-check sentence for `**Uses:**`, within the word cap.
- A Uses reader beside the Touching reader; the three-way overlap test in the hold, with the two new wait lines.
- The rank tweak: a task whose Touching others use launches first.
- `test-work-parallel.sh` cases: use/change waits both ways, use/use runs together, no Uses line, `none`, a shared file.
- DOCUMENTATION.md rule 8, help/work.md, CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A task now names the files it relies on in a `**Uses:**` line (written by the readiness check), and a parallel `work` run holds a task apart from one changing a file it uses, in either direction, and launches first the task whose changes others use.

Tests run: `bash docs/tests/test-work-parallel.sh` (193 passed), `test-work-pipeline.sh` (58), `test-dep-work.sh` (147), `test-policy.sh` (245), `test-plan-shape.sh` (48), `test-docs.sh`, `test-commands.sh` (clean).

### Decided
- Decided: fixed help/work.md Parallel paragraph rewrapped (one line ran past 120 columns), and test-work-parallel.sh now checks that the manual and help/work.md name **Uses:**,, because no test pinned the Done-when docs item
- Decided: fixed rule 8 in DOCUMENTATION.md reworded to fit the Uses line in (manual back to 2500 words), because the added Uses text put the manual at 2527 words, over test-manual-lean.sh's 2500 cap, failing the full suite
- Consequence: a task carries a `**Uses:**` line in its `## Grounding` beside `**Touching:**`, was none, because the run needs to know what a task relies on, not only what it changes.
- Consequence: a parallel run now holds a task that uses a file another running task changes, was run side by side, because one checkout means a worker would test against a half-finished edit.
- Decided: `sprintbias_declared_files FILE uses` reads the Uses line with the same path rules as Touching, because one reader keeps `none`, shared files, braces and directories behaving the same on both lines.
- Decided: `_paths_overlap` / `_files_overlap` moved from `work.sh` to `lib.sh` as `sprintbias_paths_overlap` / `sprintbias_files_overlap`, because `work.sh` sat at its 2750-line cap and the cap rule says move code out (now 2723 lines).
- Decided: the hold checks shares first, then uses, then changes, and the wait line is said once per reason and file, because the shared-file line must stay as it was and a repeat line adds nothing.
- Decided: the rank key "used by N queued tasks" sits after the dependency chain and before Touching size, because the task asks the chain to rank first.
- Decided: the work prompt's "Announce" line keeps naming Touching only, because the readiness check writes Uses and the work prompt sits under its word cap; the manual (rule 8) asks agents to keep both current.
- Decided: help/work.md's Parallel paragraph trimmed one word elsewhere to stay within the 1,100-word page cap.
- Decided: rule 8 in `DOCUMENTATION.md` was reworded to fit Uses in without adding words, because the Uses text pushed the manual to 2,527 words, over its 2,500 cap (`test-manual-lean.sh`). A check in `test-work-parallel.sh` now keeps the manual and help/work.md naming `**Uses:**`.

### Edges found
- No Uses line: a task runs as before (`_uses_files` empty; test-work-parallel section 3, test-dep-work).
- `**Uses:** none`: uses nothing, runs alongside (section 2b, #235).
- Shared file: `CHANGELOG.md` on Uses holds nothing apart (section 2b, #236/#237).
- Use/use: two tasks using the same file run side by side (section 2b, #233/#234).
- Reverse hold: a queued task changing a file a running task uses waits (section 2b, #242).
- Chain beats use-rank: a task with a dependent launches before the one its file is used by (sections 2b and 9).
- Malformed (breaker, fixed): a plain `- Uses: …` bullet in `## Notes`, which sits above `## Grounding`, was read as the Uses line, so the real Grounding line was skipped and the hold missed. `sprintbias_declared_files … uses` now reads only the bold `**Uses:**` form the manual and readiness check write (test-work-parallel section 3).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- CHANGELOG.md
- docs/tests/test-work-parallel.sh

### Rules checked
- Smallest change that meets Done when — pass (docs/sprintbias/scripts/work.sh:2457-2470, one hold function extended, no new command)
- Record each call as a Decided: line — pass (task ## Completed ### Decided)
- Keep each source of truth in step — pass (DOCUMENTATION.md:86, docs/sprintbias/help/work.md:76, CHANGELOG.md:14)
- Prompt fragment carries its contract under the word cap — pass (docs/sprintbias/scripts/gate-lib.sh:248; test-policy.sh 245 passed)
- Test each Done when case without a person — pass (docs/tests/test-work-parallel.sh sections 2b, 3, 9)
- Edge cases: malformed / neighbors — fail, fixed (docs/sprintbias/lib.sh:3291)

**Proof**: 2026-12-02 · bash docs/tests/test-work-parallel.sh && bash docs/tests/test-work-pipeline.sh && bash docs/tests/test-commands.sh · pass
**Breaker**: 17 cases tried · 1 fixed · 0 filed — Uses forms (none with a note, N/A, None., list form, `**Uses**:`, bullet, CRLF, lowercase), Touching list then Uses, Notes-bullet shadowing (fixed), directory Uses, `all` mode untouched, rank cost (60 tasks ≈ 4 s once per run), neighbors test-plan-shape/test-dep-work/test-policy/test-docs green. · $1.00

**Polished**: 2026-12-02 · 2 fixed · 0 filed

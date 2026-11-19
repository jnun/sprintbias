# Task 589: work launches the ready task with the longest chain behind it first

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: 594, 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-dep-work.sh
**Refined**: 0
**Reworked**: 0

## Problem

`work` launches ready tasks lowest ID first. When a long chain hangs off a high-numbered task, small independent tasks take the slots first, and the plan's end date moves out by the length of that chain. Launching the task with the most work waiting behind it first shortens the whole run for free.

## Done when (automated)

- [x] Among runnable tasks, both the parallel pool (`_try_launch`) and the sequential pick (`_pick`) launch the one with the most transitive dependents inside the run's task set first, then the larger task (its **Touching:** path count, or #591's size score when that helper exists in `lib.sh` at build time), then the lowest ID. A stub run with chain 12 → 13 → 14 and independents 10 and 11 launches 12 first, both at `--jobs 1` and in a sequential run (`bash docs/tests/test-dep-work.sh`)
- [x] Ties keep today's order: a queue with no dependency edges and no **Touching:** lines launches lowest ID first (`bash docs/tests/test-dep-work.sh`)
- [x] A dependency cycle or a **Depends on** id outside the run's task set counts no chain and never hangs or crashes the ordering (`bash docs/tests/test-dep-work.sh`)
- [x] Parallel runs keep the existing shared-file rule: two tasks whose **Touching:** lists overlap never run at once, and the pool still cannot stall on overlap alone (`bash docs/tests/test-work-parallel.sh`)
- [x] `work --dry-run` lists the tasks in launch order with each task's chain length (its transitive dependents in the run) (`bash docs/tests/test-work-parallel.sh`)
- [x] The order comments in `work.sh`, the work prompt ("Prefer lowest-ID runnable first" becomes the new order, and its "Tasks (in order)" list follows it), and `help/work.md` ("in order (by leading number)") describe the new order (`./sprint.sh validate --docs`, `./sprint.sh validate --commands`)
- [x] A 24-task queue computes its order in under 2 seconds (`bash docs/tests/test-dep-work.sh`)

## Signoff (human)

None — the stub runs prove the order.

## Notes

- Pure shell or python3 over the **Depends on** edges (`sprintbias_meta_value`, `sprintbias_iter_id_list`, `sprintbias_dependents_of`). No AI involved.
- Decided: compute each task's chain length once per run (after the queue is built and gated), not on every poll, because the edges inside the run do not change mid-run and the pool polls every few seconds.
- Decided: chain length counts only dependents inside this run's task set, because a dependent outside the run never launches this run and so cannot shorten it.
- Decided: the second key is the **Touching:** path count, with #591's size score used only if #591 has already landed a shared helper; no **Depends on** 591, because the count alone delivers the outcome and #591 can switch the key when it lands.
- Decided: a doing/ resume task keeps going first, as today, because it is unfinished work already claimed.
- Decided: one plain CHANGELOG.md bullet under ## Unreleased (### Changed), because the launch order is user-facing.

## References

docs/sprintbias/scripts/work.sh (parallel pool launch loop, sequential _pick, the work prompt's ordering line)
docs/sprintbias/lib.sh (sprintbias_dependents_of, sprintbias_unmet_deps, sprintbias_iter_id_list)
docs/sprintbias/help/work.md (order description, line 3)
docs/tests/test-dep-work.sh, docs/tests/test-work-parallel.sh (stub runs)

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; work's help must stay in step), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (change steps, CHANGELOG bullet), `DOCUMENTATION.md` (manual's "Run in dependency order" line stays true; no change needed)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- `help/work.md` says work picks tasks "in order (by leading number)" and the work prompt says "Prefer lowest-ID runnable first" → both are rewritten to the new order in this task, since they describe the behavior it changes.
- The first outcome named only `--jobs 1`, which runs the parallel pool, not the sequential `_pick` → the stub test covers both paths.

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/tests/test-dep-work.sh, docs/tests/test-work-parallel.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `_try_launch` (work.sh ~2512) scans TASK_FILES in index order and takes the first runnable, non-overlapping task; TASK_FILES comes from `_queue_files`, sorted by id (~625).
- The sequential `_pick` loop (~2606) also takes the lowest-index runnable task.
- `--dry-run` (~743) lists TASK_FILES in id order with READY / waits-on notes, no chain length.
- The shared-file rule (`_overlaps_running`, `_declared_files`, `_files_overlap`) exists and stays as is.
- `sprintbias_dependents_of` (lib.sh ~3488) gives direct reverse edges across all stages; it does not walk them transitively or limit them to the run.

### Remaining work
- One ranking helper: transitive in-run dependents, then size, then id; cycle-safe; computed once per run.
- `_try_launch` and `_pick` iterate in that rank; overlap and post-landing holds unchanged.
- `--dry-run` prints the launch order with chain lengths.
- Comments, the prompt's ordering line and task list, and `help/work.md` updated; CHANGELOG bullet.
- Stub tests: 10, 11, 12→13→14 launches 12 first (pool and sequential); no-edge queue stays lowest-ID; cycle and out-of-run deps are safe; 24-task order under 2 s; dry-run output.

### Questions for the developer
None — task is fully defined.


## Plan Think

- **Verdict:** KEEP — `work.sh:2507` and `work.sh:2636` both pick lowest-ID runnable first; the prompt at `work.sh:1507` says the same.

## Completed

**Summary**: `work` sorts its queue once per run into launch order (doing/ resumes first, then most transitive dependents inside the run, then most **Touching:** paths, then lowest ID), so the parallel pool and the sequential pick both start the longest chain first, and `work --dry-run` prints that order with each task's chain.

Tests run: `bash docs/tests/test-dep-work.sh` (98 passed; 104 after the breaker), `bash docs/tests/test-work-parallel.sh` (83 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`. Tier 1 (`bash docs/tests/run-all.sh`) hit the 10-minute tool limit after 37 of 64 scripts; the other 27 ran one by one and all passed.

### Outside this task (left as found)
- `test-loop.sh` "one pause between the two passes" fails only when the shell exports `SPRINTBIAS_FAST=on`, and passes with it unset. The test sandbox should unset it; I told #586's session, which is editing that test.
- `test-chat-folder.sh` "quit: no temp file left (sprintbias-handoff.*)" fails in the half-context handoff code, which belongs to #516.
- `test-manual-lean.sh` "manual is 3911 words (> 3900)" fails because of another task's in-flight `DOCUMENTATION.md` edit. This task does not touch the manual.

### Decided
- Decided: one `_rank_tasks` pass reorders `TASK_FILES` after the queue is built, gated and its doing/ prereqs prepended, and `_try_launch` / `_pick` keep taking the first runnable entry, because both loops already scan in list order; the overlap and post-landing holds are untouched.
- Decided: a cycle partner adds no chain (a task counts only dependents it reaches that do not reach it back), because cycle members never launch and their mutual edges are not work waiting behind them.
- Decided: the ranking runs in awk over rows the shell builds with `sprintbias_meta_value` and `sprintbias_iter_id_list`, not python3, because work.sh has no python3 dependency today.
- Decided: a ranking that comes back incomplete keeps id order, because a helper step never breaks the run.
- Decided: #591 has not landed a size helper, so the second key is the **Touching:** path count.

### Edges found
- Shell: a `case` pattern inside `<( … )` fails to parse under bash 3.2; rows are built in the function body first.
- Errexit: a `while` loop whose last body command is a false `[ ] &&` returns non-zero under `set -e`; written as `if`.
- Config: `SPRINTBIAS_FAST=on` in the environment makes a bare `work` run the pool; the sequential stub run passes `--steady`.
- Neighbors: the size key split **Touching:** on commas while the shared-file rule reads the same line with `_declared_files`, so a bullet list or a `- **Touching:**` / plain `Touching:` label counted 0 paths, `none` counted 1, and a note like `help/ (work, plan, promote)` counted 4; it now counts `_declared_files` (moved ahead of `_rank_tasks` so both run before the queue is ranked).

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-dep-work.sh:323, docs/tests/test-work-parallel.sh:302)
- Each test sets up what it needs — pass (docs/tests/test-dep-work.sh:329)
- Edge cases: round trips (every **Touching:** and **Depends on** form people write) — fail, fixed (docs/sprintbias/scripts/work.sh:776; docs/tests/test-dep-work.sh:411, :430)
- Edge cases: again and after — pass (docs/tests/test-dep-work.sh:428, :440)
- Edge cases: empty, one, many, malformed — pass (docs/tests/test-dep-work.sh:377, :405)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/scripts/work.sh:776); failed twice, evidence added to #600
- Helper steps never break the run (incomplete ranking keeps id order) — pass (docs/sprintbias/scripts/work.sh:818)
- Each Decided: line holds up — pass (docs/sprintbias/scripts/work.sh:753)

**Breaker**: 9 cases tried · 1 fixed · 0 filed · $1.32

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- docs/tests/test-dep-work.sh
- docs/tests/test-work-parallel.sh
- CHANGELOG.md

**Proof**: 2026-11-16 · bash docs/tests/test-dep-work.sh; bash docs/tests/test-work-parallel.sh; ./sprint.sh validate --commands; ./sprint.sh validate --docs · pass

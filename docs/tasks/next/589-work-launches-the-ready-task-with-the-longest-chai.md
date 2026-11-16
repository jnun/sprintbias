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

- [ ] Among runnable tasks, both the parallel pool (`_try_launch`) and the sequential pick (`_pick`) launch the one with the most transitive dependents inside the run's task set first, then the larger task (its **Touching:** path count, or #591's size score when that helper exists in `lib.sh` at build time), then the lowest ID. A stub run with chain 12 → 13 → 14 and independents 10 and 11 launches 12 first, both at `--jobs 1` and in a sequential run (`bash docs/tests/test-dep-work.sh`)
- [ ] Ties keep today's order: a queue with no dependency edges and no **Touching:** lines launches lowest ID first (`bash docs/tests/test-dep-work.sh`)
- [ ] A dependency cycle or a **Depends on** id outside the run's task set counts no chain and never hangs or crashes the ordering (`bash docs/tests/test-dep-work.sh`)
- [ ] Parallel runs keep the existing shared-file rule: two tasks whose **Touching:** lists overlap never run at once, and the pool still cannot stall on overlap alone (`bash docs/tests/test-work-parallel.sh`)
- [ ] `work --dry-run` lists the tasks in launch order with each task's chain length (its transitive dependents in the run) (`bash docs/tests/test-work-parallel.sh`)
- [ ] The order comments in `work.sh`, the work prompt ("Prefer lowest-ID runnable first" becomes the new order, and its "Tasks (in order)" list follows it), and `help/work.md` ("in order (by leading number)") describe the new order (`./sprint.sh validate --docs`, `./sprint.sh validate --commands`)
- [ ] A 24-task queue computes its order in under 2 seconds (`bash docs/tests/test-dep-work.sh`)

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


<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-11-16 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

# Task 591: plan check reports a plan's shape: critical path, shared files, oversized tasks

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: 592, 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-plan-shape.sh
**Refined**: 0
**Reworked**: 0

## Problem

Plans are reviewed task by task, so nothing shows that one member bundles a migration, a sign-in rule change, a new screen and updates to about 88 test suites. Such a task outlives a worker session and blocks everything after it. The shape of a plan (its longest chain, its shared files, its oversized members) can be computed in plain shell before any AI reads it.

## Done when (automated)

- [ ] `./sprint.sh plan check N` prints a Shape block: member count, critical-path length in tasks, the widest set that can run at once, the groups of members whose **Touching:**, References or `### Files changed` paths overlap, and one flag line per oversized member (`bash docs/tests/test-plan-shape.sh`)
- [ ] A member is flagged `split` when it spans three or more of: a data migration, a behavior or rule change, a UI change, an update to existing test suites; or has more than 8 Done when items; or lists more than 15 Touching paths. It is flagged `sweep` when its Done when updates existing suites en masse. The rule is written once in the code and in `help/plan.md` (`bash docs/tests/test-plan-shape.sh`)
- [ ] A fixture shaped like the field task (migration, sign-in rule, signup screen, about 88 suites) is flagged `split` and `sweep`, and a one-file fix is not flagged (`bash docs/tests/test-plan-shape.sh`)
- [ ] `plan start` prints the same flags as warnings and starts the plan anyway (`bash docs/tests/test-plan-lifecycle.sh`)
- [ ] The Shape block for a 24-member plan takes under 2 seconds (`bash docs/tests/test-plan-shape.sh`)
- [ ] Edge cases each print a Shape block and never crash or hang: a plan with no members (no Shape block, report unchanged), one member (path 1, widest 1, no overlap groups), a **Depends on** cycle (counted as no chain, named once), a dependency outside the plan (ignored for the path), a member with no task file (skipped, counted missing), and a Touching line with URLs, line suffixes (`lib.sh:12`) and prose like `and/or` (not read as paths) (`bash docs/tests/test-plan-shape.sh`)
- [ ] The Shape block is advice: `plan check N`'s exit code and Next line are the same with and without flagged members, and existing plan check output still passes (`bash docs/tests/test-plan-lifecycle.sh`, `bash docs/tests/test-work-plan.sh`)

## Signoff (human)

- [ ] Run `./sprint.sh plan check 43` and read the Shape block cold: the critical path, the overlap groups and each flag's reason make sense without opening the tasks.



## Notes

- Each flag names its reason in plain words ("migration + UI + suite sweep"), so a person or `plan think` can act on it without rereading the task.
- The size score this computes is what #589 uses as its second sort key.
- Decided: one lib.sh helper computes a member's shape (kinds, Done when count, Touching count, size score, flag and reason); plan-check.sh, plan-start.sh and later #589 call it, because the rule must live once in the code.
- Decided: paths come from the path reader `_declared_files` in `docs/sprintbias/scripts/work.sh:2173`, lifted into lib.sh and called by work.sh unchanged, because it already strips URLs, line suffixes and prose like `and/or`, and the file-collision check and the overlap groups must agree on what a path is.
- Decided: the four kinds are read from keyword sets over the member's title, Problem and Done when (migration: migration, migrate, schema, column, table, backfill; rule change: rule, permission, policy, validation, sign-in, auth, behavior; UI: screen, page, form, button, UI, view; suite update: an existing test suites/tests update), written once in the helper and listed in `help/plan.md`, because plain shell keyword matching is fast and predictable, and `plan think` (#592) does the judgment.
- Decided: `sweep` fires when one Done when item updates existing suites across 10 or more suites, or says all/every suite, because a fixed count stops a two-suite edit from being flagged while the field task (about 88) is.
- Decided: critical path and widest set count plan members only, over **Depends on** edges inside the plan; the widest set is the largest group at one depth in a longest-path layering, because it is linear time and gives the number `--jobs` needs.
- Decided: flags print only for members still in backlog/, next/ or blocked/, because landed members cannot be split and #592 splits only backlog/ and next/; the counts still include every member.
- Decided: the Shape block prints after the Definition rollup and before the member table, in the existing two-space indented style, because it describes the plan before the per-member detail (doc-style.md ## Terminal Cards).
- Consequence: `plan check N` and `plan start` print a Shape block and `split` / `sweep` flag words people read, was none, because a plan's shape is visible before any worker runs; the words are plain verbs and the flag line says why.
- Decided: the 2-second bound is met with one pass per member file (awk), no grep per lookup, because a grep per hold lookup pushed plan check over its bound before (docs/project.md ## Known edges, #545).

## References

docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/lib.sh (sprintbias_plan_causes, sprintbias_dep_list)
docs/sprintbias/scripts/work.sh (_declared_files, the Touching path reader)
docs/sprintbias/help/plan.md (plan check section)
docs/tests/test-plan-lifecycle.sh
docs/tests/test-work-plan.sh

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; no new command or flag, so unchanged), `docs/guides/running-tests.md` (unit-script contract the new test follows), `CLAUDE.md` (## Human-owned actions), `CONTRIBUTING.md` (change steps: help page and CHANGELOG in step)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Terminal Cards (Shape block layout); `docs/sprintbias/guides/test.md` → ## Edge cases (the edge-case Done when line); `docs/guides/running-tests.md` → unit-script contract (sandboxed project, ends `Results: N passed, M failed`)
**Terms:**
- None.
**Conflicts:**
- The flag word `split` matches the `split` command, which #527 retires → the flag line reads "split: <reason> — plan think splits it", so it points at `plan think`, never the `split` command.
- #589 says it uses #591's size score only if the helper has landed, with no Depends on 591 → no change here; the helper is named and documented in lib.sh so #589 can switch to it.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/scripts/plan-check.sh` prints state, lifecycle, definition, member table, flags, causes and why; no shape, critical path, overlap or size output.
- `docs/sprintbias/scripts/plan-start.sh:243-260` has only a soft member-count warning (over 10).
- `docs/tests/test-plan-shape.sh` does not exist; grep finds no shape, oversized or sweep logic in lib.sh or the scripts.
- A reusable path reader exists: `_declared_files` in `docs/sprintbias/scripts/work.sh:2173`.

### Remaining work
- One lib.sh shape helper (kinds, counts, size score, flag + reason) and a plan-level pass (member count, critical path, widest set, overlap groups, cycle-safe).
- Lift `_declared_files` into lib.sh; work.sh calls it unchanged.
- Shape block in `plan check N`; the same flags as warnings in `plan start`, which still starts.
- The rule written in `help/plan.md`; a CHANGELOG `### Added` bullet.
- New `docs/tests/test-plan-shape.sh` (field-task fixture, one-file fix, edge cases, 24-member timing); a `plan start` warning case in `docs/tests/test-plan-lifecycle.sh`.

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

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

- [x] `./sprint.sh plan check N` prints a Shape block: member count, critical-path length in tasks, the widest set that can run at once, the groups of members whose **Touching:**, References or `### Files changed` paths overlap, and one flag line per oversized member (`bash docs/tests/test-plan-shape.sh`)
- [x] A member is flagged `split` when it spans three or more of: a data migration, a behavior or rule change, a UI change, an update to existing test suites; or has more than 8 Done when items; or lists more than 15 Touching paths. It is flagged `sweep` when its Done when updates existing suites en masse. The rule is written once in the code and in `help/plan.md` (`bash docs/tests/test-plan-shape.sh`)
- [x] A fixture shaped like the field task (migration, sign-in rule, signup screen, about 88 suites) is flagged `split` and `sweep`, and a one-file fix is not flagged (`bash docs/tests/test-plan-shape.sh`)
- [x] `plan start` prints the same flags as warnings and starts the plan anyway (`bash docs/tests/test-plan-lifecycle.sh`)
- [x] The Shape block for a 24-member plan takes under 2 seconds (`bash docs/tests/test-plan-shape.sh`)
- [x] Edge cases each print a Shape block and never crash or hang: a plan with no members (no Shape block, report unchanged), one member (path 1, widest 1, no overlap groups), a **Depends on** cycle (counted as no chain, named once), a dependency outside the plan (ignored for the path), a member with no task file (skipped, counted missing), and a Touching line with URLs, line suffixes (`lib.sh:12`) and prose like `and/or` (not read as paths) (`bash docs/tests/test-plan-shape.sh`)
- [x] The Shape block is advice: `plan check N`'s exit code and Next line are the same with and without flagged members, and existing plan check output still passes (`bash docs/tests/test-plan-lifecycle.sh`, `bash docs/tests/test-work-plan.sh`)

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
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh (_declared_files), docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/help/plan.md, docs/guides/command-matrix.md, docs/tests/test-plan-shape.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/fixtures/plan-board/clean.golden, docs/tests/test-work-parallel.sh, docs/tests/test-dep-work.sh, CHANGELOG.md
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

## Plan Think

- **Verdict:** KEEP — `plan-check.sh` prints no Shape block, there is no `docs/tests/test-plan-shape.sh`, and the path reader `_declared_files` (work.sh:2173) still lives only in work.sh.

## Test log

- `bash docs/tests/test-plan-shape.sh` — the one-file fix, two-suite and eight-item cases read "flagged": the needle `#11    ` also matched the member table row. Tightened the needles to the flag word (`#11    s`); 39 passed.
- `bash docs/tests/test-plan-lifecycle.sh` — `golden differs under TZ=UTC`: the new Shape lines (expected; golden rewritten, Shape lines only) and `fast: on` vs `fast: off`, because the worker session's `SPRINTBIAS_FAST=on` leaked into the sandbox. The test now unsets `SPRINTBIAS_FAST`; 400 passed.
- One earlier `test-plan-lifecycle.sh` run, alongside three other suites, failed `a proof line holding a stray byte still counts`; it passed on the two reruns after and touches the task index, which this change does not.

- `bash docs/tests/run-all.sh` (the full suite, once; it was cut off when the session dropped, after about 6,300 lines) — three failures, none from this change:
  - `test-manual-lean.sh`: `manual is 3907 words (> 3900)`. My one-line DOCUMENTATION.md addition was part of that, so I took it back (the Shape block is documented in `help/plan.md`). The manual still reads 3922 words from #516's edit to DOCUMENTATION.md, which is that task's to trim.
  - `test-loop.sh` (`one pause between the two passes`) and `test-crew.sh` (the orcha rules): both fail only with the worker session's `SPRINTBIAS_FAST=on` set. With `env -u SPRINTBIAS_FAST` they pass, 76/0 and 387/0. Filed as #609.

## Completed

**Summary**: `plan check N` prints a Shape block (members, critical path, widest set, Depends on loops, shared-path groups and `split` / `sweep` flags for oversized unlanded members) and `plan start` prints the same flags as warnings, from one shape rule in lib.sh.

Tests run: `bash docs/tests/test-plan-shape.sh` (51 passed after the breaker), `bash docs/tests/test-plan-lifecycle.sh` (400 passed), `bash docs/tests/test-work-plan.sh` (11 passed), `bash docs/tests/test-work-parallel.sh` (83 passed), `bash docs/tests/test-dep-work.sh` (104 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`.

### Decided
- Decided: the path reader moved to lib.sh as `sprintbias_declared_files FILE [all]`, and work.sh's `_declared_files` is a one-line call to it; the default mode keeps the Touching-only behavior byte for byte, and `all` adds the References and `### Files changed` sections as tagged lines, because the collision check and the overlap groups must read paths the same way.
- Decided: the shared-file list (`PARALLEL_SHARED_FILES`) is read once per shell by `sprintbias_shared_files_init`, and the changelog never forms an overlap group, because the collision check exempts it for the same reason.
- Decided: overlap prints one line per set of members sharing paths (largest sets first, up to 3 paths a line and 6 lines, then `+N more`), because per-path lines repeat the same member set many times on a real plan.
- Decided: an **Owner**: human member counts toward the member total but adds no link to the path or widest set, because agents never work it.
- Decided: a cycle member is one that reaches itself over in-plan **Depends on** edges (pruning members with no live prerequisite, then no live dependent, narrows the search first); members downstream of a loop still get their depth with the loop dropped, so the path stays meaningful. Changed in review: pruning alone named a member between two loops as looping and dropped it from the path.
- Decided: overlap groups compare paths the way work's `_paths_overlap` does (a folder holds its files, a partial path like `lib.sh` names the longer path it ends in); the shorter path folds its members into the longer one, because the collision check and the Shape block must agree on which members share a file.
- Decided: in `all` mode a bold field line (`**Proof**:`, `**Breaker**:`) ends the `### Files changed` section, because the test scripts a Proof line names were run, not changed.
- Decided: **Depends on** ids are read inside the one shape awk (N, #N, N-M, none), mirroring `sprintbias_iter_id_list`, instead of a meta lookup per member, because the 2-second bound wants one pass per member file.
- Decided: the size score is Done when items + Touching paths + 3 per kind + 5 for a sweep, written beside the rule in lib.sh, because a later launch order can sort by one number.
- Decided: `plan start` prints the flags after its member-count warning and adds `Starting anyway; ./sprint.sh plan think N splits them.`, because the warning should say what to do about it.

### Edges found
- Neighbors: `test-work-parallel.sh` and `test-dep-work.sh` lifted `_declared_files` out of work.sh by name; they now load `sprintbias_declared_files` from lib.sh too.
- Again and after: a test that runs inside a worker session inherits `SPRINTBIAS_FAST`; the plan-board golden now unsets it, and the same leak in test-loop and test-crew is filed as #609.
- Malformed: a member whose **Depends on** names itself reads as a loop of one.
- Malformed: an empty member file had no row, so every later member's flag and Touching count shifted onto its neighbor (the field task's flag printed on the empty #N); `_sprintbias_shape_rows` now gives each file its row.
- Malformed: a member between two **Depends on** loops was named as looping and left out of the path; a cycle member must now reach itself.
- Neighbors: overlap groups matched paths exactly while work's collision check holds `lib.sh` against `docs/sprintbias/lib.sh` and `db/migrations/` against a file in it; the Shape block now folds them the same way. Evidence added to #600.
- Round trips: the `**Proof**:` line after `### Files changed` read its test scripts as changed files (on #591 itself, `docs/tests/test-work-plan.sh`), making false overlap groups; a bold field line now ends the section.

### Assumptions
- The keyword sets read prose literally, so a task that describes a migration or UI without doing one (such as #592, which describes the field task) gets a flag; `plan think` judges it.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/help/plan.md
docs/guides/command-matrix.md
docs/tests/test-plan-shape.sh
docs/tests/test-plan-lifecycle.sh
docs/tests/fixtures/plan-board/clean.golden
docs/tests/test-work-parallel.sh
docs/tests/test-dep-work.sh
CHANGELOG.md
docs/tasks/backlog/600-write-the-check-for-rule-neighbors-code-that-reads.md

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-plan-shape.sh:194)
- Each test sets up what it needs, without .env, keys, network or clock — pass (docs/tests/test-plan-shape.sh:11, docs/tests/test-plan-lifecycle.sh:12)
- Log a failing test under ## Test log — pass (this file, ## Test log)
- A person-only check goes under ## Signoff (human) and joins the plan's human test — pass (docs/tasks/review/598-*.md:25)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:3934, docs/sprintbias/lib.sh:4057)
- Edge cases: round trips — fail, fixed (docs/sprintbias/lib.sh:3823)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/lib.sh:4093); second fail with no Check: line, evidence added to #600
- Edge cases: again and after — pass (docs/tests/test-plan-shape.sh:230)
- Each Decided: line holds up — fail, fixed (the cycle Decided line, replaced above)
- Existing users: what changes is written in plain words — pass (CHANGELOG.md:16)

**Breaker**: 14 cases tried · 4 fixed · 0 filed · $1.60

**Proof**: 2026-11-16 · bash docs/tests/test-plan-shape.sh, bash docs/tests/test-plan-lifecycle.sh, bash docs/tests/test-work-plan.sh, bash docs/tests/test-work-parallel.sh, bash docs/tests/test-dep-work.sh · pass

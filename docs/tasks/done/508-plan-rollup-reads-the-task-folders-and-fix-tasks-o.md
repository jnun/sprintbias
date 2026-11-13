# Task 508: Plan rollup reads the task folders and fix tasks once per run

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 38
**From plan**: none
**Depends on**: 506, 507, 510
**Dependents**: 509
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-plan-lifecycle.sh docs/tests/test-loop.sh
**Refined**: 0
**Reworked**: 0

## Problem

The plan rollup is slow and gets slower as a project grows: on this repo bare `plan check` takes about 3.7s and `status` 7.9s, and a 20-plan, 400-task board took 23s and 46s. The cost is not `find` (380 calls, about 3ms each) but `sprintbias_plan_open_fixes`, which runs grep and sed over every open task file once per plan (plans x open tasks), plus counts recomputed per plan and plan ids read through `sprintbias_list_plans`, which counts every plan's members again. Separately, a task moved between folders by another process mid-run reads "no task file on disk" in 9 of 15 runs, because the per-folder lookups can miss a file in flight.

## Done when (automated)

- [x] On a seeded 30-plan, 600-task fixture, bare `plan check` and `status` each run `find`, `grep` and `sed` a fixed number of times that does not grow with plans x tasks; the bound is set by the implementer and asserted through counting PATH wrappers in new tests in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] One **Fixes** index per run replaces the per-plan scan; counts are passed into `sprintbias_plan_state`; plan ids for the bare view come from a plain glob (through task 506's listing), not `sprintbias_list_plans`. Covered by the count assertions above.
- [x] In one process with the index built, a `mv` of a task to another folder followed by a stage and path lookup returns the new folder. Assertion in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] A bogus index variable inherited from the environment changes nothing: lib.sh clears it when sourced. Assertion in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] Race: a background loop that flips a task between `next/` and `review/` 15 times while plan check runs never makes it read missing. Assertion in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] Stage precedence holds: with one id in both backlog/ and done/, the stage reads backlog (first match in `SPRINTBIAS_STAGES` wins), as today. Assertion in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] One outcome reader: plan-check.sh's `outcome_result` (first `**Result**:` anywhere, case-sensitive) and loop.sh's `_outcome_result` (first `**Result**:` anywhere through `sprintbias_meta_value`, lowercased) become one lib function, scoped to the `## Outcome` block and lowercased, that both call. `bash docs/tests/test-loop.sh` and `bash docs/tests/test-plan-lifecycle.sh` pass.
- [x] `docs/tests/fixtures/plan-board/clean.golden` is byte-identical: `bash docs/tests/test-plan-lifecycle.sh`. `bash docs/tests/run-all.sh` passes.
- [x] `CHANGELOG.md` gains one `## Unreleased` → `### Fixed` bullet: plan check and status no longer slow down with project size or lose a task moved mid-run.

## Signoff (human)

- [ ] `./sprint.sh status` and `./sprint.sh plan check` in this repo and one larger real project feel instant, and each plan line reads the same as before the change.

## Notes

- Decided: process counts are the proof. Timing asserts flake on shared machines; counts are deterministic.
- Decided: merge the two outcome readers deliberately, so `**Result**: Failed` reads `failed` in both scripts. If the golden changes, record a one-line reason.
- Decided: the one outcome reader reads the first `**Result**:` inside the `## Outcome` section only, lowercased and trimmed, because loop.sh documents it as "the **Result** of its ## Outcome stamp" and `sprintbias_meta_value` alone is not section-scoped (it takes the first match anywhere, indented lines included), so a quoted or indented `**Result**:` elsewhere in the body would still be read.
- Decided: **Depends on** adds 506 and 507, because 506 builds the shared plan listing the bare view's glob goes through and 507 builds `clean.golden` and its seed fixture, which this task keeps byte-identical.
- Decided: antifragile lookup. On an index miss, or when `[ -f ]` on the indexed path fails, rescan with `find` once before saying missing. That one fallback fixes the race and any staleness.
- Build the index once in the parent shell before any `$(...)`: a subshell's index dies with it. Lookups are pure bash (`case` on a newline string, parameter expansion): no `| awk` or `| grep` per id. bash 3.2 has no associative arrays, no `mapfile`, no `${v,,}`.
- Only the read-only views (plan check, status) build the index; scripts that move files (plan start, work, promote) never read it. lib.sh clears the variable when sourced and never exports it.
- Measure first (count calls with PATH wrappers or `bash -x`) and fix the largest cost; the breaker's numbers above are the starting point.
- Decided: the index is sparse indexed arrays keyed by task id, not a newline string, because bash 3.2 has indexed arrays and a lookup then costs no scan of a 600-line string.
- **Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-check.sh, sprint.sh, docs/sprintbias/scripts/loop.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-loop.sh, CHANGELOG.md

## References

docs/sprintbias/lib.sh (sprintbias_task_stage, sprintbias_task_path, sprintbias_member_standing, sprintbias_dep_landed, sprintbias_plan_open_fixes, sprintbias_plan_counts, sprintbias_list_plans)
docs/sprintbias/scripts/loop.sh (_outcome_result)
docs/sprintbias/scripts/plan-check.sh (outcome_result, bare view ALL_IDS via sprintbias_list_plans)
sprint.sh (status plan rollup)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (stage order `SPRINTBIAS_STAGES`, task lookup, plan counts and state, meta reader), `docs/sprintbias/scripts/plan-check.sh` (plan check views), `sprint.sh` (status plan rollup), `docs/sprintbias/scripts/loop.sh` (outcome read for budget stops), `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` (plan goals G2 and Decided), `docs/tests/fixtures/plan-board/` (golden, built by #507).
**Standards:** `docs/guides/running-tests.md` → test ladder (targeted tests, then `bash docs/tests/run-all.sh`); `CONTRIBUTING.md` → Making a change, step 4 (one CHANGELOG bullet); plan 38 ## Decided → one golden kept byte-identical or changed with a one-line reason. No new design calls: output is unchanged.
**Terms:**
- None. The project has no glossary yet (#486 writes LEXICON.md).
**Conflicts:**
- Task says the merged reader is "scoped through `sprintbias_meta_value`", but that function is not section-scoped (first `**Result**:` anywhere, leading whitespace allowed) → the lib function scopes to `## Outcome` itself, then lowercases; recorded in Notes as Decided.
- Task vs current code: `docs/tests/fixtures/plan-board/clean.golden` does not exist yet → #507 builds it; **Depends on** now lists 506, 507, 510.
- Task names `sprintbias_plan_state` taking counts: it already accepts a counts line as its second argument, and plan-check.sh passes one; sprint.sh status (line ~570) does not → status passes the counts it already holds.
- Task vs current code (after #506/#507 landed): plan-check.sh already reads its own outcomes through lib.sh's section-scoped `sprintbias_outcome_result`, the bare view already lists plans through `sprintbias_plan_files` (not `sprintbias_list_plans`), and status already passes counts through the shared `sprintbias_plan_summary` → those criteria hold as built; this task merges loop.sh's reader into the same lib function and builds the index.
- Task notes "case on a newline string" for lookups → sparse bash indexed arrays keyed by the numeric task id (bash 3.2 has them), O(1) per lookup with no pattern scan over a long string; recorded as Decided.
- "Plan rollup", "Fixes index" are not glossary terms → read as "the per-plan counts and state" and "one id-to-target list of open fix tasks built once per run"; suggest #486 add "plan rollup".

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprintbias_task_stage` / `sprintbias_task_path` (lib.sh ~1565-1588) still run one `find` per stage per lookup; no index variable exists and lib.sh clears none.
- `sprintbias_plan_open_fixes` (lib.sh ~3101) still loops every open task file with `sprintbias_meta_value | grep` per plan; `sprintbias_plan_counts` calls it once per plan.
- plan-check.sh bare view reads ids through `sprintbias_list_plans | awk` (line ~519), which recomputes each plan's rollup.
- Two outcome readers remain: plan-check.sh `outcome_result` (line ~85) and loop.sh `_outcome_result` (line ~151).
- `docs/tests/fixtures/plan-board/` does not exist yet (#507 builds it).

### Remaining work
- Per-run task index (built in the parent shell, never exported, cleared when lib.sh is sourced) used by stage and path lookups, with one `find` rescan on a miss or a vanished path; stage precedence by `SPRINTBIAS_STAGES` order.
- One open-fix index per run feeding every plan's counts; status passes counts into `sprintbias_plan_state`; bare plan check takes ids from the shared listing glob.
- One lib outcome reader scoped to `## Outcome`, lowercased, called by plan-check.sh and loop.sh.
- New assertions in `docs/tests/test-plan-lifecycle.sh`: PATH-wrapper call counts on a seeded 30-plan, 600-task board; mv-after-index lookup; bogus inherited variable; 15-flip race; backlog-over-done precedence; golden byte-identical.
- One `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-plan-lifecycle.sh` → stopped after "plan check prints all 30 plans": the new `calls` helper ran `cat` on a counter file that did not exist (find ran 0 times), and `set -e` with pipefail ended the script. Fixed: the helper prints 0 for a missing counter.

## Completed

**Summary**: plan check and status now read the task folders and their header fields once per run into an index, so the plan rollup costs a fixed number of processes at any project size and a task moved mid-run is found in its new folder.

Measured on a 30-plan, 600-task board with counting PATH wrappers:

| view | before (find / grep / sed) | after |
|------|----------------------------|-------|
| plan check | 12,330 / 27,511 / 15,030 (184s with wrappers) | 0 / 6 / 2 (under 1s) |
| status | 12,330 / 28,780 / 16,503 (211s) | 0 / 16 / 5 (about 1s) |

In this repo: `plan check` 0.35s, `status` 0.8s (from 3.7s and 7.9s).

Tests run: `bash docs/tests/test-plan-lifecycle.sh` (341 passed), `bash docs/tests/test-loop.sh` (68 passed), `bash docs/tests/test-status-feedback.sh` (50 passed), `bash docs/tests/test-dep-graph.sh` (29 passed), `bash docs/tests/run-all.sh` (53 of 53 scripts green).

### Decided
- Decided: the index caches the five header fields the rollup reads (Owner, Held, Fixes, Reworked, Crew), the proof flag and the Outcome result, from one awk over every task file, because these were the per-member grep and sed calls; any other field still reads the file.
- Decided: a cached field is used only while the file sits at its indexed path (`[ -f ]` and the same path string), because a moved or replaced file must read live.
- Decided: a lookup that misses rescans with one `find` over every stage folder in `SPRINTBIAS_STAGES` order (one process instead of six), and scans once more when the indexed file vanished, because a file moving to an earlier folder mid-scan can slip past one pass. This also speeds up every script that never builds the index.
- Decided: plan files are read in pure bash (members, title, latch in one pass) and the plan summary and counts no longer fork per member, because forks, not just execs, were the remaining cost.
- Decided: status's review/ list reads **Tests**, **Proven by** and **Owner** for every review/ file in one awk, and its person-task scan uses the index, because those per-file reads were status's cost outside the plan rollup.
- Decided: the golden stays byte-identical; no output changed.

### Edges found
- race: a task moving between folders while the six-`find` lookup ran read "no task file"; fixed by the index plus the single-find rescan.
- precedence: with one id in two folders (the same id twice in one folder), the index takes the first `SPRINTBIAS_STAGES` folder, then the first file by name; the old scan took readdir order within a folder.
- padded ids: `007-x.md` is never indexed (a padded id is not a task id lookup key), so a lookup of `007` still finds it through the scan, as before.
- empty files: an empty review/ file still lists under sign-off (the status awk reads files in order with getline).
- inherited state: `SPRINTBIAS_TASK_INDEXED`/`SPRINTBIAS_IDX_*` from the environment are unset when lib.sh is sourced.
- encoding: a task file holding a non-UTF-8 byte (a Latin-1 `é` in a title) made macOS awk abort the index build ("illegal byte sequence"), silently dropping every later file's **Fixes** pair and cached fields, so a plan lost its open fix; the same byte aborted status's review/ list awk (later review/ tasks vanished) and the live `sprintbias_has_proof` (a proven task read unproven). Fixed: those awks, and status-task.sh's proof-line awk, run under `LC_ALL=C` (every label they match is ASCII).
- scale: one awk given every task path failed with "argument list too long" past ARG_MAX (about 6,000 done/ files with long slugs, 16,000+ with ordinary ones; done/ grows forever), leaving the index empty and every open fix uncounted. Fixed: the paths go through `xargs -0`, one awk at normal size and more batches only past the limit.

### Assumptions
- "A fixed number of times" reads as a bound that does not grow with plans or tasks on a healthy board; a blocked/ member with an open question and a doing/ claim still read their own file (bounded by how many such members there are, not by plans x tasks). Bound asserted: find 5, grep 40, sed 20.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/loop.sh
- sprint.sh
- docs/tests/test-plan-lifecycle.sh
- docs/sprintbias/scripts/status-task.sh
- CHANGELOG.md

**Proof**: 2026-11-10 · bash docs/tests/test-plan-lifecycle.sh · bash docs/tests/test-loop.sh · bash docs/tests/run-all.sh · pass

**Breaker**: 17 cases tried · 2 fixed · 0 filed · $1.56

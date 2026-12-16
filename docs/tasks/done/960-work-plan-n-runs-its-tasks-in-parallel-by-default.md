# Task 960: work plan N runs its tasks in parallel by default, as the manual says

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: #961
**Held**: fix #972
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-fast.sh
**Refined**: 0
**Reworked**: 0

## Problem

DOCUMENTATION.md (## Crew) says `work plan:N` runs a plan of clear tasks in parallel, but `work.sh` runs one task at a time unless `--fast`, `--parallel`, `--jobs` or `FAST` is on (`sprintbias_fast_parallel` in `gate-lib.sh`). A client's plan run went `parallel: 0, jobs: 1`, and two independent tasks took nearly two hours in line. A parallel run needs no fast mode: workers run with auto permissions either way, and the Touching and Uses holds keep overlapping tasks apart.

## Done when (automated)

- [x] Goal (a plan run is parallel by default as the manual says): `work plan N` (and `work plan:N`) with no flag runs 2 jobs; a plan with one task left runs it sequentially, as any one-task queue does; `--steady` runs one at a time; `--jobs N` and `--fast` keep their counts; a plain `work` queue and `work <id>` keep today's default. `sprintbias_fast_parallel` decides it and the test calls it directly. `bash docs/tests/test-fast.sh`
- [x] Goal (the manual and the command agree): `help work` and DOCUMENTATION.md say a plan run is parallel by default and `--steady` runs it one task at a time; a case in `test-fast.sh` greps both files for it. `bash docs/tests/test-fast.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: plan runs only, because plan start organizes a plan's members and checks them for overlap, while a plain queue may hold anything.
- Decided: 2 jobs, not fast mode's 4, because without fast mode a person may be watching the run.
- Decided: a plain queue keeps one task at a time with no new hint line, because the Goal promises plan runs and `help work` already names `--jobs`; a hint needs an overlap pass over the queue before every sequential run, work the plan does not need.
- Decided: `sprintbias_fast_parallel` (`gate-lib.sh:662`) takes the plan id as a second argument and is the one place the default is set, because `work.sh:113` already calls it after flag parsing, where `PLAN_ID` is known.
- #897 (tests that share data take turns) and #961 (a slot per proof) make parallel plan runs safe for tests that share data; overlapping **Tests** scripts already take turns.
- Decided: builds after #961, because both rewrite the **Parallel and fast** paragraph of `help/work.md` and the run's slot setup in `work.sh`; the machine-wide slot lands first, then the default turns parallel on over it and extends the paragraph #961 wrote.
- Decided: `work plan N` through `pipeline.sh` gets the default too, because the pipeline passes `plan N` on to `work.sh`, where `sprintbias_fast_parallel` settles it.
- Decided: fast mode on a plan run keeps 4 jobs, because fast mode's count is the larger, explicit choice.
- Source: client feedback on plan 4 (2026-12-14): "Run tasks in parallel by default when their Touching lists don't overlap."

## References

docs/sprintbias/scripts/gate-lib.sh (`sprintbias_fast_parallel`)
docs/sprintbias/scripts/work.sh (flag parsing, the mode line)
docs/sprintbias/help/work.md (Parallel and fast), DOCUMENTATION.md (## Crew)
docs/guides/command-matrix.md

## Grounding

**Touching:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-fast.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/pipeline.sh
**Sources:** `DOCUMENTATION.md` (the manual: ## Crew promises a parallel plan run), `docs/sprintbias/help/_registry` (command catalog; `help/work.md` is the `work` page), `docs/guides/command-matrix.md` (command surfaces cross-checked)
**Standards:** `CLAUDE.md` → ## Guiding principles (4, instruct positively: help and manual state the parallel default and `--steady` as the path); `docs/sprintbias/guides/doc-style.md` → the wording of the help and manual lines
**Terms:**
- None.
**Conflicts:**
- `DOCUMENTATION.md` ## Crew says `work plan:N` runs in parallel; `work.sh` runs a plan sequentially unless fast mode or a flag is on → the code follows the manual (a plan run defaults to 2 jobs), and `help work` gains the line.
- `help/work.md` **Parallel and fast** ties parallel runs to fast mode only → the paragraph names the plan-run default (2 jobs) beside fast mode's 4, extending the text #961 writes.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_fast_parallel` (`gate-lib.sh:662`) takes only STEADY; it turns parallel on only in fast mode, so `work plan N` runs at `parallel: 0, jobs: 1`.
- `work.sh` already parses `--steady` (`_STEADY=1`), `--jobs N`, `--parallel`, `--fast` and sets `PLAN_ID` before line 113, and line 1338 drops any one-task run to sequential.
- `test-fast.sh` **Parallel** cases call the function directly through `par`, with no plan argument.
- `help/work.md` **Parallel and fast** names fast mode only; `DOCUMENTATION.md:238` already says plan runs are parallel.

### Remaining work
- `sprintbias_fast_parallel` takes the plan id as a second argument: with a plan id, no parallel flag, no `--steady` and fast mode off, `PARALLEL=1 MAX_JOBS=2`; `work.sh:113` passes `"$PLAN_ID"`.
- `test-fast.sh` cases: plan, no flag → `1 2`; plan + `--steady` → `0 …`; plan + `--jobs 6` → `1 6`; plan + fast on → `1 4`; no plan, fast off → `0 2` (queue and `work <id>` unchanged); the call-site grep matches the new argument.
- `help/work.md` and `DOCUMENTATION.md` ## Crew say a plan run is parallel by default (2 jobs) and `--steady` runs it one task at a time; a `test-fast.sh` case greps both.
- `command-matrix.md` `work plan N` row names the default; one `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Test log

- 2026-12-14 · sent back: fix pass: `bash docs/tests/test-work-resume.sh` exited 1 in the full suite → fix #972
- 2026-12-14 · re-check: prerequisite #961 was sent back (fix #975); re-run this task's tests once #975 lands


## Completed

**Summary**: `sprintbias_fast_parallel` takes the plan id, so `work plan N` runs 2 jobs by default; `help work`, the manual's ## Crew and the command matrix say so, and `--steady` runs a plan one task at a time.

### Decided
- Consequence: `work plan N` with no flag runs its tasks 2 at a time, was one task at a time unless `--fast`, `--parallel`, `--jobs` or FAST was on, because the manual already promised a parallel plan run and plan start checks members for overlap.
- Decided: the plan branch sets only `PARALLEL=1` and keeps `MAX_JOBS` (work.sh's default 2, or `--jobs N`), so one count default lives in work.sh, because a second literal 2 would drift.
- Decided: the manual's ## Crew line now reads "A plan run (`work plan:N`) of clear tasks is parallel by default (2 jobs; `--steady` runs one task at a time)", because the old line promised parallel without saying how to opt out.
- Decided: the pipeline needed no change: `sprintbias_plan_args` turns `plan N` into `plan:N`, which it passes on to each round's work.sh, where `PLAN_ID` is set before `sprintbias_fast_parallel` runs.
- Overlap: #961 (review/) wrote the slot lines of the **Parallel and fast** paragraph; this task adds the plan-run default in front of them and leaves #961's text as it is.

### Assumptions
None.

### Edges found
- Again and after: a plan with one task left still runs sequentially (work.sh drops any run of one task to sequential after the count); unchanged.
- Neighbors: `lib-work-parallel.sh` s11's "sequential" mode ran `work plan 5` with no flag, so once a plan run turned parallel by default its two-task cases ran in parallel and the sequential follow-on path lost its coverage while still passing; it now passes `--steady`, and a new check asserts each mode runs as it names (fails without the fix).

### Tests
- `bash docs/tests/test-fast.sh` — 142 passed: plan, no flag → `1 2`; plan + `--steady` → `0 2`; plan + `--jobs 6` → `1 6`; plan + fast → `1 4`; no plan, fast off → `0 2`; work.sh passes `"$PLAN_ID"`; `help work` and DOCUMENTATION.md state the default and `--steady` (guards: a client's `work plan N` ran `parallel: 0, jobs: 1`).
- Neighbours (they run stubbed `work plan` runs, so the new default reaches them): test-work-parallel-plan, test-work-plan-close, test-work-plan-close-stop, test-work-plan-set, test-work-pipeline, test-work-cost-plan, test-work-cost-rounds, test-edge-cases-signoff, test-finish-rule, test-plan-board, test-command-matrix-smoke, test-crew, test-chat-folder-plan, test-start, test-status-feedback, test-plan-think-report: all pass. `bash docs/tests/test-commands.sh` and `bash docs/tests/test-docs.sh` pass.

### Files changed
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/test-fast.sh
- CHANGELOG.md
- docs/tests/lib-work-parallel.sh (breaker: s11 sequential mode passes `--steady`)

### Rules checked
- Prove each Done when with the fewest, fastest checks — pass (docs/tests/test-fast.sh:154, calls `sprintbias_fast_parallel` directly)
- Each check fails when the behavior it proves breaks — fail, fixed (docs/tests/lib-work-parallel.sh:729, s11 "sequential" silently ran parallel; the new mode check fails without `--steady`)
- Each test case names the real failure it guards — pass (docs/tests/test-fast.sh:153, docs/tests/lib-work-parallel.sh:734)
- Keep each source of truth in step with the code — pass (DOCUMENTATION.md:238, docs/sprintbias/help/work.md:119, docs/guides/command-matrix.md:142)
- Record each call as a Decided: line — pass (task ## Notes and ### Decided)
- Instruct positively (help and manual state the default and `--steady` as the path) — pass (docs/sprintbias/help/work.md:119)
- Edge cases (empty, one, many; neighbors) — pass (one-task plan sequential: work.sh:1335; pipeline passes `plan:N` through: pipeline.sh:38)

**Breaker**: 14 cases tried · 1 fixed · 0 filed · $1.22

**Proof**: 2026-12-14 · bash docs/tests/test-fast.sh; bash docs/tests/test-work-parallel-plan.sh · pass

# Task 951: s15b proves the small-task batch edges by calling the batch functions, without seven whole work runs

**Feature**: none
**Created**: 2026-12-14
**Plan**: 74
**From plan**: 73
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel-plan.sh
**Refined**: 0
**Reworked**: 0

## Problem

Section s15b of `docs/tests/lib-work-parallel.sh` proves seven batch edges with seven whole stubbed `work` runs. Each edge is a decision `_batchable` or `_batch_from` in `work.sh` makes, and both can be called directly: they read only `TASK_FILES`, `LAUNCHED`, `COUNT`, `WORKING_DIR`, `BATCH_MAX` and an open-slot function, and call only `lib.sh` helpers. The same file already calls `work.sh` functions this way: section s3 loads `_declared_files` from `$WORK` by name with `awk` and `eval`. One edge has no check at all: under `work count N`, `COUNT` is the run's limit, and a batch must stay inside it.

#937 left s15 and s15b whole, judging that batching needed a `work.sh` change to be callable; it does not.

## Done when (automated)

- [x] Goal, edges by function: s15b proves each edge by calling `_batchable` and `_batch_from` (loaded by name from `$WORK`, as s3 does), with no whole `work` run: no small task, one small task, six small tasks on one file batching as 3 members then 1 (4 then 2 with the lead), a blank or other-word Size and ` Small `, a member that depends on another, a small task in doing/ (a resume), and a small task on another file. `bash docs/tests/test-work-parallel-plan.sh`
- [x] Goal, the untested edge: s15b proves a batch stays inside `COUNT`: four small tasks on one file with `COUNT=2` give a batch of one member beside the lead. `bash docs/tests/test-work-parallel-plan.sh`
- [x] Goal, speed proved: s15b starts no worker session: `$STUB_EVENTS` holds no `session` or `work-start` line after its calls. `bash docs/tests/test-work-parallel-plan.sh`
- [x] Safe failure: when `awk` finds any of `_batchable`, `_batch_from`, `_is_runnable` or `_declared_files` missing in `$WORK` (a rename), s15b fails with one plain check line naming the missing function, before any edge check runs, so a rename can never pass as an empty batch. `bash docs/tests/test-work-parallel-plan.sh`
- [x] Goal, the pool's behavior kept: s15 keeps its whole runs, in both modes: one session per batch, each member landing with its own Proof line, a failing member held in doing/ while the others land, and a member without ## Completed resuming alone. `bash docs/tests/test-work-parallel-plan.sh`
- [x] Goal, test-only: the work changes no file under `docs/sprintbias/`; ### Files changed lists only `docs/tests/lib-work-parallel.sh` (s15b and its header's section 15 line), and the batch functions it loads are the ones `work.sh` runs. `bash docs/tests/test-work-parallel-plan.sh`

## Signoff (human)

None — the script proves it.

## Notes

- Decided: test-only, because the functions are already callable by name and a product change made only for a test risks the batching behavior.
- Decided: s15 keeps its runs, because landing, one session per batch and the failing member are the pool's behavior after `_batch_from` returns, which no function returns.
- Expected gain: s15b drops from about 12 s wall / 10 s CPU to about a second (measured alone, 2026-12-14, load 3.5). The script's wall time stays about the same, since the s11 and s13+s14 groups (about 15 s each) set it; the gain is less load on the machine during a suite run. Record the s15b group's CPU seconds before and after under ## Completed.
- `_batchable` calls `_is_runnable` and `_declared_files` (one-liners in `work.sh`); load all four by name. Run the calls in a subshell on the board with its `lib.sh` sourced, the way `lb` does (`cd "$B" && . docs/sprintbias/lib.sh`), because `sprintbias_unmet_deps` finds a dependency's folder from `docs/tasks/` under the current folder. Build tasks with `small` as s15b does now, so Size, Depends on and Touching read from real files.
- Set `WORKING_DIR=docs/tasks/doing` and `BATCH_MAX=4` as `work.sh` does, `TASK_FILES` to the board's `docs/tasks/next/` (and `doing/`) files in queue order, `LAUNCHED` to the tasks already launched, and `COUNT` to the queue length or the count limit. Six on one file: the first call gives 3 members (`LAUNCHED=0`), the second, from index 4 with `LAUNCHED=4`, gives 1.
- Decided: the test-only line is proven by ### Files changed, not `git diff --quiet -- docs/sprintbias/`, because the tree already carries uncommitted `docs/sprintbias/` edits from other work, so that command fails before this task starts.
- Load one-liners with an end pattern that also matches a `}` closing the same line (as in `awk '/^(_is_runnable|_declared_files|_batchable|_batch_from)\(\) \{/{g=1} g{print} g&&/\}$/{g=0}'`, or check each with `declare -F` after the `eval`); s3's `/^\}/` end runs past a one-liner into the next function. `declare -F NAME` after the `eval` gives the Safe failure check its missing name.
- Decided: COUNT=2 with four small tasks gives one member, because `_batch_from` stops when `LAUNCHED + members + 1` reaches `COUNT` (0+1+1=2).
- `_batch_from`'s open-slot argument is a function name; a stub that returns 0 stands in for `_pool_open`.
- #897 and #898 (plan 68) also change `lib-work-parallel.sh`; their Touching lines keep a work run from running them beside this task.

## References

docs/sprintbias/scripts/work.sh (`_batchable`, `_batch_from`, `_is_runnable`, `_declared_files`, `COUNT`)
docs/tests/lib-work-parallel.sh (s15, s15b, the header's section 15)
docs/tests/lib-work-parallel.sh (s3: functions loaded by name; `lb`; `small`)
docs/sprintbias/guides/test.md ## Proving work (prove a decision at the smallest unit that makes it)
docs/tasks/done/937-the-full-suite-runs-fewer-whole-stubbed-work-runs.md (## Completed, Decided on s15 and s15b)

## Grounding

**Touching:** docs/tests/lib-work-parallel.sh
**Uses:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/tests/lib-work-stub.sh, docs/tests/test-work-parallel-plan.sh

**Sources:** `docs/sprintbias/scripts/work.sh` (the batch decisions `_batchable`, `_batch_from` and the run's `COUNT`), `docs/tests/lib-work-parallel.sh` (the work pool suite, sections s3, s15, s15b)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work (drive one function; a whole run only when the outcome is the whole run; each check fails when its behavior breaks), `docs/guides/running-tests.md` (targeted test while building, full suite at plan close)
**Terms:**
- None.
**Conflicts:**
- Done when's `git diff --quiet -- docs/sprintbias/` fails on the current tree, which holds other uncommitted `docs/sprintbias/` edits → the line is proven by ### Files changed and the targeted test (Decided in ## Notes).
- #897 and #898 also touch `docs/tests/lib-work-parallel.sh` → no dependency; the shared Touching line keeps them from running beside this task.

## Questions

**Status: READY**

### Already complete
- `work.sh` `_batchable` (line ~2107) and `_batch_from` (~2116) read only `TASK_FILES`, `LAUNCHED`, `COUNT`, `WORKING_DIR`, `BATCH_MAX` and an open-slot function, and call `_is_runnable`, `_declared_files` and `lib.sh` helpers: callable by name, no product change needed.
- `_batch_from` already caps a batch by `COUNT` (`LAUNCHED + ${#_BATCH[@]} + 1 < COUNT`); no test proves it.
- s3 already loads `work.sh` functions with `awk` + `eval`; `lb` runs on the board with `lib.sh` sourced; `small` builds Size/Depends/Touching tasks.
- s15b today proves its seven edges with seven whole `work --no-break` runs; s15 holds the pool's whole-run checks.
- None of the Done when lines is met yet.

### Remaining work
- Rewrite s15b to load `_batchable`, `_batch_from`, `_is_runnable`, `_declared_files` by name and call them in a board subshell for the seven edges, with no `work` run.
- Add the `COUNT=2` edge: four small on one file → one member beside the lead.
- Fail with one named check when any of the four functions is missing after loading.
- Check `$STUB_EVENTS` holds no `session`/`work-start` line after s15b.
- Keep s15 as is; update the header's section 15 line; record s15b CPU seconds before and after under ## Completed.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: s15b now proves the small-task batch edges, plus the new `work count N` edge, by calling `_batchable` and `_batch_from` loaded by name from `work.sh`, with no whole `work` run.

### Decided
- Decided: test-only, because the functions are already callable by name and a product change made only for a test risks the batching behavior.
- Decided: s15 keeps its whole runs, because landing, one session per batch and the failing member are the pool's behavior after `_batch_from` returns.
- Decided: one helper `batch [IDX] [LAUNCHED] [COUNT]` prints the lead plus its members (empty when the lead runs alone), over the board's doing/ then next/ files in id order, because each edge then reads as one comparison against the ids a session would get.
- Decided: `WORKING_DIR` and `BATCH_MAX` are locals of s15b, read from `work.sh`'s own `WORKING_DIR=` and `BATCH_MAX=` lines (missing ones fail the named check), so every call (including a direct `lb _batchable`) sees them and a change to the cap in `work.sh` fails the many check. Changed by the breaker: they were copied as literals, so `BATCH_MAX=3` or `8` in `work.sh` still passed.
- Decided: the resume edge also checks a queued small task *is* batchable and that the queued ones still batch behind the resume, so the `!` cannot pass on any error.
- Decided: the functions load with a literal awk pattern that ends a one-liner on its own line, because s3's `/^\}/` end runs past a one-liner into the next function.

### Edges found
- False pass: `BATCH_MAX` changed to 3 or 8 in `work.sh` left s15b green, because s15b set its own `BATCH_MAX=4`; fixed by reading `BATCH_MAX` and `WORKING_DIR` from `$WORK` (lib-work-parallel.sh:952).
- False pass: a negated check (`! lb _batchable …`) passed when the call died on an unbound `WORKING_DIR`; fixed by scoping the variables to s15b and adding a positive control in the same check.

### Checks run
- `bash docs/tests/test-work-parallel-plan.sh`: 132 passed, 0 failed (22 s wall).
- s15b alone: before 12.6 s wall / 10.1 s CPU (4.63 user + 5.49 sys, load ~5); after 0.9 s wall / 0.8 s CPU.
- Mutation proof, each on a mutated copy of `work.sh` fed to s15b through `$WORK`: COUNT cap removed → the count check fails; any Size accepted → empty and malformed fail; doing/ batchable → again fails; dependencies ignored → the dependent check fails; `BATCH_MAX` off by one → many fails; overlap check removed → the other-file check fails; `_batchable` or one-liner `_is_runnable` renamed → the single line "work.sh defines the batch functions (missing: NAME)" fails before any edge check.

### What each new test guards
- empty / one / many / malformed / dependent / again / other file: the same edges as before, now at `_batchable` and `_batch_from`.
- count: a batch never takes the run past `work count N` (`LAUNCHED + members + 1 < COUNT`).
- no worker session started: s15b stays a function-level test.
- work.sh defines the batch functions: a rename cannot pass as an empty batch.

### Files changed
- docs/tests/lib-work-parallel.sh

### Rules checked
- Prove a decision at the smallest unit (drive one function) — pass (docs/tests/lib-work-parallel.sh:933)
- Each check fails when the behavior it proves breaks — fail, fixed (docs/tests/lib-work-parallel.sh:952)
- A new test runs in seconds — pass (s15b alone 0.9 s wall)
- Each test names the real failure it guards — pass (docs/tests/lib-work-parallel.sh:951)
- Each test sets up its own data, no .env/network/clock — pass (docs/tests/lib-work-parallel.sh:933)
- Done when met and Proof passed — pass (docs/tasks/review/951-s15b-proves-the-small-task-batch-edges-by-calling.md:132)

**Breaker**: 16 cases tried · 1 fixed · 0 filed · $0.88

**Proof**: 2026-12-14 · bash docs/tests/test-work-parallel-plan.sh · pass

# Plan 73: A faster suite and a fix pass that reads every command

**Finished**: 2026-12-14 · **Members**: 4

## Goal

Every plan close waits on the full suite, so its three slowest scripts prove
the same behavior sooner and wait on events, not seconds, so a busy machine
cannot fail them. Every outside failure becomes a fix task whose Tests can
run, so no plan stalls on a fix that can never pass. The stale-refs check reads
only files that exist. Budgets are goals: a number never blocks a test or
shipped work.

## Why

- Order: #946 and #942 first (small, separate files), then #937, the large cut.
- Decided: #937 runs before plan 68, because #897 and #898 add unit cases to `lib-work-parallel.sh` and should add them to the leaner shape #937 leaves.
- Decided: #937's baseline is the CPU and elapsed columns #931 added to `docs/tmp/run-all-times`, because plan 72's full-suite run is the first to write both.

## Decided

- Decided: each member carries a **Touching:** line and no member **Depends on** another (#937 test libs, #942 `test-no-stale-refs.sh`, #946 `lib.sh`, `signoff-lib.sh`, `test.md`, `test-promote-break.sh`), because no two share a file or build on each other's work; the order under ## Why is a preference work may follow, not a build order.
- Decided: nothing merges, because #937, #942 and #946 change separate areas and none rebuilds another.
- Decided: #937 puts one `wait_for` helper in `lib-work-stub.sh` that the resume and parallel libs wait through, with a grep check and a capped-wait case in `test-work-resume.sh`, because three copies of the same poll is the slow, flaky shape the Goal removes and a wait without a cap can hang the suite.
- Decided: #937 names `test-run-all-summary.sh` for the Goal's "budgets are goals", because that existing check already proves a `slow:` line leaves the exit code alone and #937 is the member that runs nearest the budget.
- Decided: #937's baseline is the newest `docs/tmp/run-all-times` at work start, because the 2026-12-14 run already reads lower than the Problem's plan 72 numbers.
- Decided: #946 adds a case for two lines naming the same script and a re-route, because the fix pass keeps one task per command and a second line's probe would otherwise vanish into a dated note; it also touches `guides/test.md`, because a `lib.sh` prompt change keeps its judgment in the phase guide.
- Decided: each member's Done when names the Goal part it delivers, and #937's empty Signoff checkbox is removed, because a machine proves every outcome in this plan.

## What changed

- #937 — The three slowest suite scripts finish sooner and pass on a busy machine: The suite's waits now go through one `wait_for` in `lib-work-stub.sh`, the resume and parallel tests wait on events instead of fixed sleeps, and the parallel script proves its overlap, hold and launch-order decisions through the functions that make them, cutting its CPU by about a third. (docs/tasks/done/937-the-full-suite-runs-fewer-whole-stubbed-work-runs.md)
- #942 — The stale-refs check reads only files that exist, and fails on one that is gone: The "not started" check in `test-no-stale-refs.sh` now greps `help/ship.md`, `scripts/ship.sh` and `scripts/signoff-lib.sh` in place of the deleted promote and edges files, and fails with one line naming any listed file that is gone. (docs/tasks/done/942-test-no-stale-refs-sh-lines-315-317-grep-the-delet.md)
- #946 — Every outside failure files a fix task whose Tests can run: The breaker now names an existing test script for each outside failure with its probe fenced under the line, and the router files a fix task with that script as **Tests** and the probe whole (or, for a command that is no test script, the command fenced and **Tests** left to the fix worker). (docs/tasks/done/946-a-failure-command-that-contains-a-backtick-reaches.md)
- #950 — Tests for plan 73: A faster suite and a fix pass that reads every command: Every member's tests and the full suite passed on the plan as built. (docs/tasks/done/950-tests-for-plan-73-a-faster-suite-and-a-fix-pass-th.md)

## Follow-ups

- #951 — The small-task batch decision becomes one lib.sh function, so test-work-parallel-plan.sh s15b proves its edges without seven whole work runs (docs/tasks/backlog/951-the-small-task-batch-decision-becomes-one-lib-sh-f.md)

# Task 884: The full suite meets its time budgets on a quiet machine

**Feature**: none
**Created**: 2026-12-11
**Plan**: none
**From plan**: 64
**Depends on**: 883
**Dependents**: none
**Parent**: 883
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task 883 split the two slowest scripts, cut their fixed waits and brought a process sweep to one `ps` (509 → 267 ps starts in test-work-parallel). Its two timing outcomes could not be read: every full run on 2026-12-11 ran beside a VM at 100–240% CPU and Spotlight (mdworker) at up to 110%, at load 30 on 10 cores. The last green run took 337 s, with test-plan-board-index 92, test-validate-tasks 85, test-work-resume 79 and test-upgrade-layout 79; the run before it took 278 s with test-polish-routing 84 (since split). Polish, plan close and release still wait on the suite.

## Done when (automated)

- [ ] Every test-*.sh in docs/tests/ finishes in under 60 s in a full `bash docs/tests/run-all.sh` at the default job count; `awk '$1 >= 60' docs/tmp/run-all-times` then prints nothing.
- [ ] The full suite finishes green in under 4 minutes wall at the default job count; `bash docs/tests/run-all.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Carried over word for word from #883's ## Done when.
- Decided: the timing outcomes are read from a run on a quiet machine (load under the CPU count before the run, no VM or Spotlight indexing busy), because #883's runs scaled each script 2.5–3.5× its alone time under outside load.
- Start by running the suite on a quiet machine. Only scripts still at 60 s or over need work. Alone on 2026-12-11: test-polish-routing 18 s, test-polish-lanes 14 s, test-chat 23 s, test-work-plan-close-stop 14 s, test-work-plan-set 14 s.
- Where the CPU goes: a small `work` run starts about 730 processes (awk 517, sed 436, grep 288 across test-work-plan-close-stop's four runs), spread over many helpers with no single hot spot; system time is about 60% of the suite's CPU. A polish run spends most of its shell time in `sprintbias_tree_list`, `_sprintbias_cfg_file_v` and `sprintbias_meta_get` (bash -x line counts).
- Decided: split a slow script by its self-contained sections before moving it on run-all's heavy list, because a split shortens both the script and the run's wall, and a heavy-list move only hides the cost.

## References

docs/tasks/review/883-the-suite-reaches-every-script-under-a-minute-and.md
docs/tests/run-all.sh
docs/guides/running-tests.md

## Grounding

**Touching:** docs/tests/test-plan-board-index.sh, docs/tests/test-validate-tasks.sh, docs/tests/test-work-resume.sh, docs/tests/test-upgrade-layout.sh, docs/tests/test-work-pipeline-lock.sh, docs/tests/test-work-backlog-prereq.sh, docs/tests/test-work-parallel.sh, docs/tests/test-plan-board.sh, new split scripts beside them in docs/tests/, docs/tests/run-all.sh, docs/guides/running-tests.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/tests/lib-checks.sh, docs/tests/lib-work-resume.sh, docs/tests/lib-work-parallel.sh, docs/tests/lib-run-all.sh
**Sources:** `docs/tests/` (the suite), `docs/guides/running-tests.md` (test ladder; the 60 s per-script budget and the `RUN_ALL_HEAVY` list), `docs/project.md` ## Known edges → Timing and load
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work (few fast targeted tests); `docs/guides/running-tests.md` → per-script budget (wait on events in place of fixed sleeps, split before a heavy-list move)
**Terms:**
- None.
**Conflicts:**
- The last recorded run (`docs/tmp/run-all-times`, 2026-12-11 09:37) shows eight scripts at 60 s or over, but it ran beside a busy VM; at this review the VM still used ~90% CPU (load 8.5 now, 27 over 15 min) → the worker first runs the suite on a quiet machine and works only the scripts still over budget.
- A second file with this id, `docs/tasks/backlog/884-the-full-suite-meets-its-time-budgets-on-a-quiet-m.md`, holds only the blank template → this file is the task; the blank duplicate is removed (`git rm || rm`) by the worker or the person.

## Questions

**Status: READY**

### Already complete
- #883 (review/) landed the split of test-polish-routing and test-chat's neighbors, the one-`ps` sweep and the 0.2 s lane check; `run-all.sh` already enforces the 60 s budget (`BUDGET_DEFAULT=60`, `slow:` lines) and writes `docs/tmp/run-all-times`.
- The last full run was green (125 of 125, 337 s) but under outside load, so neither timing outcome is proven yet.

### Remaining work
- Run `bash docs/tests/run-all.sh` on a quiet machine (load under the CPU count, no VM or Spotlight busy).
- For each script still at 60 s or over (last noisy run: test-plan-board-index 92, test-validate-tasks 85, test-work-resume 79, test-upgrade-layout 79, test-work-pipeline-lock 72, test-work-backlog-prereq 67, test-work-parallel 62, test-plan-board 62), replace fixed waits with event waits or split it by self-contained sections.
- Confirm `awk '$1 >= 60' docs/tmp/run-all-times` prints nothing and the green run's wall is under 4 minutes.
- Remove the blank duplicate `884-…-quiet-m.md`.

### Questions for the developer
None — task is fully defined.

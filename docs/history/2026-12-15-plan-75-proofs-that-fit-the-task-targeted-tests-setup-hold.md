# Plan 75: Proofs that fit the task: targeted tests, setup holds, parallel plan runs, a slot per proof

**Finished**: 2026-12-15 · **Members**: 9

## Goal

Each task's proof runs what proves that task, and a run spends its time on work it can do. A plan member's **Tests** line names a targeted test, a proof that fails on missing local setup is held with the missing setting named instead of sent to a repair it cannot win, a plan run is parallel by default as the manual says, and runs at once on one machine never share a test slot while a lone run keeps the default setup.

## Why

A client's iOS plan run (2026-12-14) took nearly two hours for two tasks: each proof ran the full 570-test suite (13 to 15 minutes), a missing `SEED_PASSWORD` cost a 78-minute failure through a useless repair round, independent tasks waited in line, and two runs shared one simulator.

## Decided

- Decided: #960 depends on #961 (and #961's Dependents names #960), because both rewrite the Parallel and fast paragraph of `help/work.md` and the run's slot setup in `work.sh`; the machine-wide slot is the foundation and the parallel default builds on it. The other shared files (#958/#961 `lib.sh`, #958/#960 `gate-lib.sh`, #959/#960 `DOCUMENTATION.md`, #959 in `work.sh`) are separate functions or sections, so the Touching holds keep them apart with no order.
- Decided: #960's **Tests** drops `test-commands.sh` and its doc Done when names a `test-fast.sh` case that greps `help/work.md` and DOCUMENTATION.md, because `test-commands.sh` checks the command catalog, not that sentence, and would pass on a wrong build.
- Decided: #961's help-sentence Done when names the s13 grep that proves it, because the suite it cited ran no check on `help/work.md`.
- Decided: each member's Done when lines name the part of the Goal they deliver (#958, #959, #960, #961), because the plan closes only when every Goal clause has a proving line.
- Decided: no merges and no Signoff (human) moves, because no member rebuilds another and every member's sign-off is already "None — the scripts prove it".

## What changed

- #958 — plan start and the readiness gate send a Tests line that names only the whole suite back for a targeted test: One lib.sh function, `sprintbias_suite_only`, now finds a **Tests** line that names only the whole suite, and plan start's organize check, the readiness gate's resume and `validate` all use it. (docs/tasks/done/958-plan-start-and-the-readiness-gate-send-a-tests-li.md)
- #959 — A proof that fails on missing local setup holds the task and names the setting, with no repair round: A harness proof that fails on missing local setup now skips the repair round and holds the task in doing/ with the setup line named and `./sprint.sh proof <id>` as the next command, and a re-run of `work <id>` reruns that proof with no session. (docs/tasks/done/959-a-proof-that-fails-on-missing-local-setup-holds-th.md)
- #960 — work plan N runs its tasks in parallel by default, as the manual says: `sprintbias_fast_parallel` takes the plan id, so `work plan N` runs 2 jobs by default; `help work`, the manual's ## Crew and the command matrix say so, and `--steady` runs a plan one task at a time. (docs/tasks/done/960-work-plan-n-runs-its-tasks-in-parallel-by-default.md)
- #972 — Fix #960: bash docs/tests/test-work-resume.sh fails: The #961 slot-claim breaker in `lib-work-parallel.sh` now holds its twelve claimers on a fifo they block on, in place of a private sleep-poll loop, so `test-work-resume.sh`'s "wait only through wait_for" guard passes again. (docs/tasks/done/972-fix-960-bash-docs-tests-test-work-resume-sh-fails.md)
- #961 — Runs at once on one machine never share a SPRINTBIAS_SLOT, and a lone run keeps the default test setup: Test slots now come from one machine-wide claim in `lib.sh` (`sprintbias_slot_claim`), so runs at once on one machine never share a `SPRINTBIAS_SLOT`, while a lone run still tests with it unset. (docs/tasks/done/961-runs-at-once-on-one-machine-never-share-a-sprintbi.md)
- #975 — Fix #961: bash docs/tests/test-work-parallel-plan.sh is flaky: A claimer reaping a dead slot lock no longer removes a lock another claimer just linked in, so two runs never share a slot. (docs/tasks/done/975-fix-961-bash-docs-tests-test-work-parallel-plan-sh.md)
- #962 — Tests for plan 75: Proofs that fit the task: targeted tests, setup holds, parallel plan runs, a slot per proof: Every member's tests and the full suite passed on the plan as built. (docs/tasks/done/962-tests-for-plan-75-proofs-that-fit-the-task-targete.md)
- #973 — Slot claimers over a dead holder's lock sometimes share a slot: the reaper removes a fresh claim: `_sprintbias_slot_take` now removes a slot lock only when the `NAME.reap` holder reads a non-empty, dead pid from it, so an absent or empty lock (possibly a claim linked in that instant) stays, and s13 guards the empty-lock case. (docs/tasks/done/973-slot-claimers-over-a-dead-holder-s-lock-sometimes.md)
- #974 — Fix plan 75: bash docs/tests/test-work-forks.sh is flaky: The process-start count in test-work-forks.sh now leaves out the two kinds of start whose number depends on timing, so it reads the same under any load. (docs/tasks/done/974-fix-plan-75-bash-docs-tests-test-work-forks-sh-is.md)

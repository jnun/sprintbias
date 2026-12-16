# Plan 76: Runs spend time on work they can do: blame, resume and count proofs right, and record each step

**Finished**: 2026-12-15 · **Members**: 13

## Goal

A run spends its time on work it can do, and records where that time went. A proof that fails in another task's files files a fix on that task and waits on it; a held task resumes by proving first and starts a session only if the proof still fails; a script the full suite runs counts as the suite; a project's fast rule checks become `Check:` lines that run on every task; the test count reads a script loop as a loop; the journal records each landing step with its time and result; and a plan run runs its test task in the same run that starts the plan, once, after every member has landed, in exec and emit mode alike, with `ship plan:N` naming the command that lands what is open.

## Why

Audits of two live runs on 2026-12-14 (a client's iOS plan on 0.0.173, and plan 75 here) found these: #222 spent a repair round on #171's code, an 18-minute session rerunning finished proofs, and every proof ran half the full suite through a wrapper `TEST_SUITE` the suite check missed.

## Decided

- Decided: the Goal names the plan's test-task flow (#969, #976, #971, #970), because those four members delivered no part of the Goal as written.
- Decided: each member's Done when opens with the part of the Goal it delivers (all ten), because the plan's tests read each member against its part.
- Decided: #965 depends on #967, because both change `_TEST_RUNS_PY` and `_test_runs_step` in work-lib.sh; #967 sets which words count as scripts, then #965 sorts those scripts into targeted or whole.
- Decided: #970 depends on #969, because the `work plan N` it names lands the test task in one run only after #969.
- Decided: #971 depends on #976, because emit's one command runs exec's path, and #976's launch rule there is the one place that holds the test task until every member lands; #971 gains a Done when on that held path.
- Decided: #964, #969 and #976 each gain a failure-path Done when (no policy doc to write to; a test task queued once on a re-run; a member with no task file), because each is a way their own change can fail that no line covered.
- Decided: #994 fixes the code, trimming the three long lib.sh comments (#965's two, #976's one) to 1-3 lines, and drops its ask for a new test case, because test-policy.sh already holds the check and its fixture; its Tests add the three behavior scripts so a comment trim that touches code fails.
- Decided: #994 gains a **Touching:** line (lib.sh) and no **Depends on**, because #965 and #976 are in review/ and #968 shares lib.sh without building anything #994 needs; work holds them apart on the file.
- Decided: no merges, because no member rebuilds another's work: #966/#963 and #969/#976 build in order on shared code, and #968 adds an event in `_step` apart from #963's branch in `_proof_step`.

## What changed

- #966 — work on an unproven task runs its proof first and starts a worker only when the proof fails: `work <id>` on any task held for failing **Tests** with its ## Completed written now proves it first with no session, and starts a session only if the proof still fails off setup. (docs/tasks/done/966-work-on-an-unproven-task-runs-its-proof-first-and.md)
- #963 — A proof that fails in another task's files files a fix on that task and waits on it, with no repair round: A harness proof that fails only in files another plan member in review/ or done/ changed now files a fix on that member and holds the task in doing/ on it (`held: fix #N on #B`, the fix in its **Depends on**), with no repair round. (docs/tasks/done/963-a-proof-that-fails-in-another-task-s-files-files-a.md)
- #965 — A Tests entry that names a script the full suite runs counts as the whole suite: A **Tests** entry naming a script the suite wrapper runs, with no filter arguments, now counts as the whole suite in the suite-only check (plan start, the gate, validate) and in the Test runs count, read by a new `sprintbias_suite_parts` in lib.sh. (docs/tasks/done/965-a-tests-entry-that-names-a-script-the-full-suite-r.md)
- #994 — Fix #965: bash docs/tests/test-policy.sh fails: The three long comment blocks in lib.sh (above `sprintbias_suite_parts`, `sprintbias_suite_only`, `sprintbias_plan_test_waits`) now read as 1-3 line contracts, so the policy check's "Comment contracts" case passes; no code changed. (docs/tasks/done/994-fix-965-bash-docs-tests-test-policy-sh-fails.md)
- #967 — The test-runs count reads a looped script name as a loop, not as a script called $t: The Test runs count now reads a script word that still holds an unexpanded `$` as one `(script loop)` run, counted in neither total, instead of a script named `docs/tests/$t.sh`. (docs/tasks/done/967-the-test-runs-count-reads-a-looped-script-name-as.md)
- #964 — profile offers a Check: line for each fast rule check the project already has: The profile prompt now finds the project's fast checks and offers each as a `Check:` line under the policy rule it enforces, writing it only once the person confirms in a live session, and listing the offers without writing in a one-shot pass or when no policy doc exists. (docs/tasks/done/964-profile-offers-a-check-line-for-each-fast-rule-che.md)
- #968 — The run journal records each landing step with its time and result: Each landing step result line now writes one `step` event (task, step, result, seconds) to the run journal from `_step_line`, with `_step` handing over its time and `timed out` for rc 124. (docs/tasks/done/968-the-run-journal-records-each-landing-step-with-its.md)
- #969 — work plan N that starts its own plan runs the plan's test task in the same run: `work plan N` reads the plan's members again after it starts the plan, and the run's look-again round reads them again each round, so the test task plan start adds runs in the same run. (docs/tasks/done/969-work-plan-n-that-starts-its-own-plan-runs-the-plan.md)
- #970 — ship plan:N on a plan with open members names the command that lands them: `ship plan:N` on a plan that is not review now ends with `Next: ./sprint.sh work plan N, then ./sprint.sh ship plan:N` when a member or fix task waits in backlog/, next/ or doing/, and keeps the plain `ship plan:N` rerun line otherwise. (docs/tasks/done/970-ship-plan-n-on-a-plan-with-open-members-names-the.md)
- #971 — Emit mode runs a plan's test task through the harness, not a worker subagent: In emit mode, a plan's test task is no longer handed to a worker subagent; the emitted instructions list it last as one shell command (`SPRINTBIAS_MODE=exec _SPRINTBIAS_PLAN_TESTS=1 ./sprint.sh work <id>`) that runs exec's test-task path alone, holds on unlanded members, files fixes when red and starts no AI session. (docs/tasks/done/971-emit-mode-runs-a-plan-s-test-task-through-the-harn.md)
- #976 — A plan's test task runs only after every other member, a follow-on that joined mid-run included, has landed: A plan's test task now launches only when every other member on the plan's member list (read at launch) has landed, so a mid-run follow-on lands first and a member with no task file holds it, named in the run's wait line and in `plan check`. (docs/tasks/done/976-a-plan-s-test-task-runs-only-after-every-other-mem.md)
- #995 — Fix plan 76: bash docs/tests/test-work-resume.sh fails: The failure was the old Test 2c check expecting a second worker session, which #966's proof-first resume made wrong; the check now expects the proof to land the task with no new session, and the script passes. (docs/tasks/done/995-fix-plan-76-bash-docs-tests-test-work-resume-sh-fa.md)
- #980 — Tests for plan 76: Runs spend time on work they can do: blame, resume and count proofs right, and record each step: Every member's tests and the full suite passed on the plan as built. (docs/tasks/done/980-tests-for-plan-76-runs-spend-time-on-work-they-can.md)

## Follow-ups

- #985 — A plan member in docs/tasks/blocked/ reads 'missing — no task file' in ship plan:N and plan check, because the task lookup (_sprintbias_locate_scan, SPRINTBIAS_STAGES) skips blocked/ (docs/tasks/backlog/985-a-plan-member-in-docs-tasks-blocked-reads-missing.md)
- #986 — work.sh is over its 2750-line cap in test-policy.sh: move code out (docs/tasks/done/986-work-sh-is-over-its-2750-line-cap-in-test-policy-s.md)

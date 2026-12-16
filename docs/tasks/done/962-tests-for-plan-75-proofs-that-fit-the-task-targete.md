# Task 962: Tests for plan 75: Proofs that fit the task: targeted tests, setup holds, parallel plan runs, a slot per proof

**Created**: 2026-12-14
**Plan**: 75
**From plan**: 75
**Depends on**: 958, 959, 960, 961, 972, 974, 975
**Tests**: bash docs/tests/test-human-test.sh, bash docs/tests/test-policy.sh, bash docs/tests/test-validate-tasks.sh, bash docs/tests/test-work-landing.sh, bash docs/tests/test-work-parallel-plan.sh, bash docs/tests/test-fast.sh, bash docs/tests/run-all.sh

## Problem

Plan 75's one final check. Once every other member is in review, `./sprint.sh work`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
`./sprint.sh plan check 75` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
`./sprint.sh proof 962 "<command>" …`.

## Done when (automated)

- [x] Every member's **Tests** passes, each once, prerequisites first.
- [x] The full suite passes, once, after every member's tests: `bash docs/tests/run-all.sh`.

## Questions

**Status: READY**

## Test log

- 2026-12-14 · 1 command(s) failed: `bash docs/tests/test-work-resume.sh` → #972
- 2026-12-14 · 2 command(s) failed: `bash docs/tests/test-work-forks.sh` → #974; `bash docs/tests/test-work-parallel-plan.sh` → #975

## Completed

**Summary**: Every member's tests and the full suite passed on the plan as built.

**Proof**: 2026-12-14 · bash docs/tests/test-work-forks.sh; bash docs/tests/test-work-parallel-plan.sh; bash docs/tests/test-human-test.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-work-landing.sh; bash docs/tests/test-work-resume.sh; bash docs/tests/test-fast.sh; bash docs/tests/run-all.sh · pass

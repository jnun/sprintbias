# Task 950: Tests for plan 73: A faster suite and a fix pass that reads every command

**Created**: 2026-12-14
**Plan**: 73
**From plan**: 73
**Depends on**: 937, 942, 946
**Tests**: bash docs/tests/test-work-resume.sh, bash docs/tests/test-work-parallel.sh, bash docs/tests/test-work-parallel-plan.sh, bash docs/tests/test-run-all-summary.sh, bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-promote-break.sh, bash docs/tests/test-policy.sh, bash docs/tests/run-all.sh

## Problem

Plan 73's one final check. Once every other member is in review, `./sprint.sh work`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
`./sprint.sh plan check 73` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
`./sprint.sh proof 950 "<command>" …`.

## Done when (automated)

- [x] Every member's **Tests** passes, each once, prerequisites first.
- [x] The full suite passes, once, after every member's tests: `bash docs/tests/run-all.sh`.

## Questions

**Status: READY**

## Completed

**Summary**: Every member's tests and the full suite passed on the plan as built.

**Proof**: 2026-12-14 · bash docs/tests/test-work-resume.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-work-parallel-plan.sh; bash docs/tests/test-run-all-summary.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-promote-break.sh; bash docs/tests/test-policy.sh; bash docs/tests/run-all.sh · pass

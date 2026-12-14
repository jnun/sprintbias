# Task 926: Tests for plan 71: Plan start builds an efficient plan and tests it once

**Created**: 2026-12-13
**Plan**: 71
**From plan**: 71
**Depends on**: 920, 919, 922, 918, 911, 921, 932, 933, 934
**Tests**: bash docs/tests/test-work-resume.sh, bash docs/tests/test-policy.sh, bash docs/tests/test-work-plan-close.sh, bash docs/tests/test-human-test.sh, bash docs/tests/test-promote.sh, bash docs/tests/test-proof.sh, bash docs/tests/test-lib-unused.sh, bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-work-forks.sh, bash docs/tests/test-validate-tasks.sh, bash docs/tests/test-plan-think-report.sh, bash docs/tests/test-plan-board.sh, bash docs/tests/test-commands.sh, bash docs/tests/run-all.sh

## Problem

Plan 71's one final check. Once every other member has landed, `./sprint.sh work`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
`./sprint.sh plan check 71` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
`./sprint.sh proof 926 "<command>" …`.

## Done when (automated)

- [x] Every member's **Tests** passes, each once, prerequisites first.
- [x] The full suite passes, once, after every member's tests: `bash docs/tests/run-all.sh`.

## Questions

**Status: READY**

## Test log

- 2026-12-13 · 3 command(s) failed: `bash docs/tests/test-lib-unused.sh` → #932; `bash docs/tests/test-no-stale-refs.sh` → #933; `bash docs/tests/test-work-forks.sh` → #934

## Completed

**Summary**: Every member's tests and the full suite passed on the plan as built.

**Proof**: 2026-12-13 · bash docs/tests/test-work-resume.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-work-plan-close.sh; bash docs/tests/test-human-test.sh; bash docs/tests/test-promote.sh; bash docs/tests/test-proof.sh; bash docs/tests/test-lib-unused.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-work-forks.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-plan-think-report.sh; bash docs/tests/test-plan-board.sh; bash docs/tests/test-commands.sh; bash docs/tests/run-all.sh · pass

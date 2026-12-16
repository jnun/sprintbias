# Task 953: Tests for plan 74: A faster suite and a fix pass that reads every command — follow-ups

**Created**: 2026-12-14
**Plan**: 74
**From plan**: 74
**Depends on**: 951, 954, 955, 957
**Tests**: bash docs/tests/test-work-parallel-plan.sh, bash docs/tests/run-all.sh

## Problem

Plan 74's one final check. Once every other member is in review, `./sprint.sh work`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
`./sprint.sh plan check 74` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
`./sprint.sh proof 953 "<command>" …`.

## Done when (automated)

- [x] Every member's **Tests** passes, each once, prerequisites first.
- [x] The full suite passes, once, after every member's tests: `bash docs/tests/run-all.sh`.

## Questions

**Status: READY**

## Test log

- 2026-12-14 · 1 command(s) failed: `bash docs/tests/test-pty.sh` → #954
- 2026-12-14 · 1 command(s) failed: `bash docs/tests/test-work-parallel.sh` → #955
- 2026-12-14 · 1 command(s) failed: `bash docs/tests/test-work-landing.sh` → #957

## Completed

**Summary**: Every member's tests and the full suite passed on the plan as built.

**Proof**: 2026-12-14 · bash docs/tests/test-work-landing.sh; bash docs/tests/test-work-parallel-plan.sh; bash docs/tests/test-pty.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/run-all.sh · pass

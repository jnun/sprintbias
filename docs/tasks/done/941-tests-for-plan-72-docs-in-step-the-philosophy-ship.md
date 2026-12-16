# Task 941: Tests for plan 72: Docs in step, the philosophy shipped, and a suite you can measure

**Created**: 2026-12-13
**Plan**: 72
**From plan**: 72
**Depends on**: 928, 929, 931, 944, 945
**Tests**: bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-policy.sh, bash docs/tests/test-person-only.sh, bash docs/tests/test-work-parallel.sh, bash docs/tests/test-five-steps.sh, bash docs/tests/test-docs.sh, bash docs/tests/test-manual-lean.sh, bash docs/tests/test-run-all-summary.sh, bash docs/tests/test-run-all-pool.sh, bash docs/tests/test-run-all.sh, bash docs/tests/run-all.sh

## Problem

Plan 72's one final check. Once every other member is in review, `./sprint.sh work`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
`./sprint.sh plan check 72` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
`./sprint.sh proof 941 "<command>" …`.

## Done when (automated)

- [x] Every member's **Tests** passes, each once, prerequisites first.
- [x] The full suite passes, once, after every member's tests: `bash docs/tests/run-all.sh`.

## Questions

**Status: READY**

## Test log

- 2026-12-13 · 1 command(s) failed: `bash docs/tests/test-person-only.sh` → #944
- 2026-12-13 · 1 command(s) failed: `bash docs/tests/test-work-parallel.sh` → #945

## Completed

**Summary**: Every member's tests and the full suite passed on the plan as built.

**Proof**: 2026-12-14 · bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-person-only.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-five-steps.sh; bash docs/tests/test-docs.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-run-all-summary.sh; bash docs/tests/test-run-all-pool.sh; bash docs/tests/test-run-all.sh; bash docs/tests/run-all.sh · pass

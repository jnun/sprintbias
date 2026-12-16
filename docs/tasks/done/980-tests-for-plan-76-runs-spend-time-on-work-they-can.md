# Task 980: Tests for plan 76: Runs spend time on work they can do: blame, resume and count proofs right, and record each step

**Created**: 2026-12-15
**Plan**: 76
**From plan**: 76
**Depends on**: 966, 963, 965, 994, 967, 964, 968, 969, 970, 971, 976, 995
**Tests**: bash docs/tests/test-work-landing.sh, bash docs/tests/test-policy.sh, bash docs/tests/test-validate-tasks.sh, bash docs/tests/test-work-landing-test-runs.sh, bash docs/tests/test-work-plan-close.sh, bash docs/tests/test-profile.sh, bash docs/tests/test-run-journal.sh, bash docs/tests/test-work-resume.sh, bash docs/tests/test-human-test.sh, bash docs/tests/test-promote-plan.sh, bash docs/tests/test-promote-plan-members.sh, bash docs/tests/run-all.sh

## Problem

Plan 76's one final check. Once every other member is in review, `./sprint.sh work`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
`./sprint.sh plan check 76` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
`./sprint.sh proof 980 "<command>" …`.

## Done when (automated)

- [x] Every member's **Tests** passes, each once, prerequisites first.
- [x] The full suite passes, once, after every member's tests: `bash docs/tests/run-all.sh`.

## Questions

**Status: READY**

## Test log

- 2026-12-15 · 1 command(s) failed: `bash docs/tests/test-work-resume.sh` → #995

## Completed

**Summary**: Every member's tests and the full suite passed on the plan as built.

**Proof**: 2026-12-15 · bash docs/tests/test-work-landing.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-work-landing-test-runs.sh; bash docs/tests/test-work-plan-close.sh; bash docs/tests/test-profile.sh; bash docs/tests/test-run-journal.sh; bash docs/tests/test-work-resume.sh; bash docs/tests/test-human-test.sh; bash docs/tests/test-promote-plan.sh; bash docs/tests/test-promote-plan-members.sh; bash docs/tests/run-all.sh · pass

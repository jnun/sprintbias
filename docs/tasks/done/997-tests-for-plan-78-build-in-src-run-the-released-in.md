# Task 997: Tests for plan 78: Build in src/, run the released install

**Created**: 2026-12-15
**Plan**: 78
**From plan**: 78
**Depends on**: 990, 1008, 1002, 991, 992, 993, 1006, 1009, 1010, 1011
**Tests**: bash docs/tests/test-release.sh, bash docs/tests/test-setup-guard.sh, bash docs/tests/test-release-tag.sh, bash docs/tests/test-upgrade-layout.sh, bash docs/tests/test-files-only.sh, bash docs/tests/test-shell.sh, bash docs/tests/test-run-all-summary.sh, bash docs/tests/test-setup-guard-update.sh, bash docs/tests/test-tests-use-src.sh, bash docs/tests/test-work-landing.sh, bash docs/tests/test-commands.sh, bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-validate-tasks.sh, bash docs/tests/test-setup-detection.sh, bash docs/tests/test-start.sh, bash docs/tests/run-all.sh

## Problem

Plan 78's one final check. Once every other member is in review, `./sprint.sh work`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
`./sprint.sh plan check 78` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
`./sprint.sh proof 997 "<command>" …`.

## Done when (automated)

- [x] Every member's **Tests** passes, each once, prerequisites first.
- [x] The full suite passes, once, after every member's tests: `bash docs/tests/run-all.sh`.

## Questions

**Status: READY**

## Test log

- 2026-12-16 · 3 command(s) failed: `bash docs/tests/test-files-only.sh` → #1009; `bash docs/tests/test-run-all-summary.sh` → #1010; `bash docs/tests/test-tests-use-src.sh` → #1011

## Completed

**Summary**: Every member's tests and the full suite passed on the plan as built.

**Proof**: 2026-12-16 · bash docs/tests/test-files-only.sh; bash docs/tests/test-run-all-summary.sh; bash docs/tests/test-tests-use-src.sh; bash docs/tests/test-release.sh; bash docs/tests/test-setup-guard.sh; bash docs/tests/test-release-tag.sh; bash docs/tests/test-upgrade-layout.sh; bash docs/tests/test-shell.sh; bash docs/tests/test-setup-guard-update.sh; bash docs/tests/test-work-landing.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-setup-detection.sh; bash docs/tests/test-start.sh; bash docs/tests/run-all.sh · pass

# Bug 23: Flaky test: bash docs/tests/test-live-progress.sh (polish)

**Severity:** LOW
**Created**: 2026-12-07

## Problem

`bash docs/tests/test-live-progress.sh` failed, then passed on a rerun (polish): 1 of 2 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its failing output:

        FAIL: first step is in the log before the CLI exits
        ▸ script FAIL (test-live-progress.sh) exit=1 · 132s

## Steps to reproduce

1. From the project root, run `bash docs/tests/test-live-progress.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/test-live-progress.sh` passes on every run.

## Notes

- 2026-12-07 16:32 · polish · 1 of 2 runs failed · 2 scripts failed in the run
- Closed by #987: the check now waits on the stub's first step and holds the stub until the log is read, in place of a fixed 1.5 s sleep.

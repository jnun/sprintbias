# Bug 11: Flaky test: bash docs/tests/run-all.sh (plan 45)

**Severity:** LOW
**Created**: 2026-11-25

## Problem

`bash docs/tests/run-all.sh` failed, then passed on a rerun (plan 45): 2 of 3 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its failing output:

      Errors
        PASS: limit: FAIL line names the timeout
        PASS: FAIL line kept
        PASS: not ok line kept
        PASS: Error line kept
      ▸ #655 100 FAIL lines: bounded at 40, one line counts the cut
        FAIL: -j 4 runs at once (11s)
                ▸ script FAIL (test-01-hang-tree.sh) timed out after 3s · 10s
                ▸ script FAIL (test-03-fail.sh) exit=3 · 0s
        ▸ script FAIL (test-run-all.sh) exit=1 · 112s
        PASS: Error mentions unknown
        FAIL: two plans: offers the highest (missing: Working plan 9)
        ▸ script FAIL (test-start.sh) exit=1 · 22s
        See docs/guides/running-tests.md

## Steps to reproduce

1. From the project root, run `bash docs/tests/run-all.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/run-all.sh` passes on every run.

## Notes

- 2026-11-25 · plan 45 · 2 of 3 runs failed


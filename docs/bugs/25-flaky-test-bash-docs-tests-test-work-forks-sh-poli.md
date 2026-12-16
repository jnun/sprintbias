# Bug 25: Flaky test: bash docs/tests/test-work-forks.sh (polish)

**Severity:** LOW
**Created**: 2026-12-11

## Problem

`bash docs/tests/test-work-forks.sh` failed, then passed on a rerun (polish): 1 of 2 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its failing output:

        FAIL: the run starts at most half the baseline (323 ≤ 318)
        ▸ script FAIL (test-work-forks.sh) exit=1 · 12s

## Steps to reproduce

1. From the project root, run `bash docs/tests/test-work-forks.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/test-work-forks.sh` passes on every run.

## Notes

- 2026-12-11 11:27 · polish · 1 of 2 runs failed · 2 scripts failed in the run
- 2026-12-11 13:17 · polish · 1 of 2 runs failed · 1 script failed in the run
- 2026-12-11 13:27 · polish · 1 of 2 runs failed · 1 script failed in the run
- Closed by #987: the count leaves out every start whose number depends on timing (sleep, the marked-pid ps, sprintbias_kill_tree's poll) and pins the result watch's grace past the run.

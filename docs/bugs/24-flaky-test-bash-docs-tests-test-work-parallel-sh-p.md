# Bug 24: Flaky test: bash docs/tests/test-work-parallel.sh (polish)

**Severity:** LOW
**Created**: 2026-12-11

## Problem

`bash docs/tests/test-work-parallel.sh` failed, then passed on a rerun (polish): 1 of 2 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its failing output:

        FAIL: plan run: 412 starts once 411 lands, and the run ends
        FAIL: plan run: both of work's tasks land
        FAIL: plan check names ship plan:5 once work lands the last task
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 63s

## Steps to reproduce

1. From the project root, run `bash docs/tests/test-work-parallel.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/test-work-parallel.sh` passes on every run.

## Notes

- 2026-12-11 04:58 · polish · 1 of 2 runs failed · 1 script failed in the run
- Closed by #987: section 18's waits for the run to end cap at 300 s, and the wake check's 30 s poll became 120 s with a 120 s bound; the checks assert event order.

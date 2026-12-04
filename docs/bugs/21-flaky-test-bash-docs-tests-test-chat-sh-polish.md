# Bug 21: Flaky test: bash docs/tests/test-chat.sh (polish)

**Severity:** LOW
**Created**: 2026-12-04

## Problem

`bash docs/tests/test-chat.sh` failed, then passed on a rerun (polish): 1 of 2 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its failing output:

        FAIL: eof: sweep ends within seconds (15s)
        ▸ script FAIL (test-chat.sh) exit=1 · 147s
      Errors
        FAIL: manual is 2503 words (> 2500)
        ▸ script FAIL (test-manual-lean.sh) exit=1 · 1s
      ▸ #655 100 FAIL lines: bounded at 40, one line counts the cut
        FAIL: 762 starts within seconds of 761's result
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 110s
        ▸ script FAIL alone (test-manual-lean.sh) exit=1 · 0s
              FAIL: manual is 2503 words (> 2500)
        See docs/guides/running-tests.md

## Steps to reproduce

1. From the project root, run `bash docs/tests/test-chat.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/test-chat.sh` passes on every run.

## Notes

- 2026-12-04 · polish · 1 of 2 runs failed


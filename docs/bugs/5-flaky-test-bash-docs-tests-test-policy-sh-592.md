# Bug 5: Flaky test: bash docs/tests/test-policy.sh (#592)

**Severity:** LOW
**Created**: 2026-11-17

## Problem

`bash docs/tests/test-policy.sh` failed, then passed on a rerun (#592): 1 of 2 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its last 20 lines:

      docs/tests/test-policy.sh: line 349: docs/sprintbias/guides/build.md: Permission denied
        PASS: resume: carries the build policy line the contract cites
        PASS: resume: no review contract
        PASS: resume: no stamp instruction
        PASS: resume stamps again: one stamp
        PASS: resume stamps again: READY
        PASS: resume restamps BLOCKED: stamp reads READY
        PASS: resume restamps BLOCKED: routes READY
        PASS: resume restamps BLOCKED: two runs
        PASS: already grounded: one run, no resume
        PASS: already grounded: no warning
        PASS: resume adds a question: verdict BLOCKED
        PASS: resume adds a question: overridden
      Stamp rewrite
        PASS: stamp mid-line above: one stamp line
        PASS: stamp mid-line above: reads the new status
        PASS: prose with the stamp mid-line kept
        PASS: prose that begins with the stamp kept
      
      Results: 179 passed, 5 failed

## Steps to reproduce

1. From the project root, run `bash docs/tests/test-policy.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/test-policy.sh` passes on every run.

## Notes

- 2026-11-17 · #592 · 1 of 2 runs failed


## Notes

- The failing run read `docs/sprintbias/guides/build.md: Permission denied`. It ran during plan 43's first `--fast` run, while plan 42's promote and parallel workers and breakers were all working in the same checkout. The test itself only reads the file, and it passes on every run alone (2026-11-17), so the likely cause is another process mid-write. If it fails again with the checkout to itself, look for a test or breaker that changes file modes under `docs/sprintbias/`.

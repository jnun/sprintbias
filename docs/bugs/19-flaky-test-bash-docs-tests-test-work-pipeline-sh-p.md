# Bug 19: Flaky test: bash docs/tests/test-work-pipeline.sh (polish)

**Severity:** LOW
**Created**: 2026-12-04

## Problem

`bash docs/tests/test-work-pipeline.sh` failed, then passed on a rerun (polish): 1 of 2 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its failing output:

        FAIL: a 24-task chain orders in under 2 s (expected 'yes', got 'no (1796384192.146672 - 1796384189.7952158)')
        FAIL: a 24-task chain with a Tests script on each orders in under 2 s (expected 'yes', got 'no (1796384197.516802 - 1796384194.58448)')
        ▸ script FAIL (test-dep-work.sh) exit=1 · 180s
      Errors
        FAIL: Missing file not counted (expected to contain '▸ Your turn — 1 task(s)')
      ▸ #655 100 FAIL lines: bounded at 40, one line counts the cut
        ▸ script FAIL (test-proof.sh) exit=1 · 321s
        ▸ script FAIL (test-work-landing.sh) timed out after 400s · 402s
        FAIL: 236 and 237 (a shared file) run side by side
        FAIL: 762 starts within seconds of 761's result
        FAIL: 762 takes 761's freed slot while 763 still runs
        FAIL: 267 (no Touching, Uses or Tests) runs alongside 261
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 189s
        ▸ script FAIL (test-work-pipeline.sh) timed out after 400s · 402s
        ▸ script FAIL (test-work-resume.sh) timed out after 400s · 404s
              FAIL: a 24-task chain orders in under 2 s (expected 'yes', got 'no (1796384192.146672 - 1796384189.7952158)')
              FAIL: Missing file not counted (expected to contain '▸ Your turn — 1 task(s)')
              FAIL: 236 and 237 (a shared file) run side by side
        See docs/guides/running-tests.md

## Steps to reproduce

1. From the project root, run `bash docs/tests/test-work-pipeline.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/test-work-pipeline.sh` passes on every run.

## Notes

- 2026-12-04 · polish · 1 of 2 runs failed
- 2026-12-04 · polish · 1 of 2 runs failed

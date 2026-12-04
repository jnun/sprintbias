# Bug 16: Flaky test: bash docs/tests/test-work-parallel.sh (polish)

**Severity:** LOW
**Created**: 2026-12-04

## Problem

`bash docs/tests/test-work-parallel.sh` failed, then passed on a rerun (polish): 1 of 2 runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited 1. Its failing output:

        FAIL: a 24-task chain orders in under 2 s (expected 'yes', got 'no (1796377268.133784 - 1796377262.789941)')
        FAIL: …with the chain head first, carrying all 23 behind it (expected '100:23', got '100:11')
        ▸ script FAIL (test-dep-work.sh) exit=1 · 117s
      Errors
        ▸ script FAIL (test-human-test.sh) timed out after 400s · 401s
        FAIL: golden differs under TZ=UTC (UPDATE_GOLDEN=1 rewrites it):
        FAIL: golden differs under TZ=Asia/Tokyo (UPDATE_GOLDEN=1 rewrites it):
        ▸ script FAIL (test-plan-board.sh) exit=1 · 162s
        FAIL: unvetted next/: the gate ran, then the worker (expected 'gate work', got 'gate work work')
        ▸ script FAIL (test-plan-lifecycle.sh) exit=1 · 82s
        FAIL: plan think reads the Shape block (expected 'It reads the plan's Shape block')
        FAIL: split members become one-session tasks (expected 'flagged `split` becomes tasks that each fit one worker session')
        FAIL: sweep moves into its own task (expected 'each `sweep` moves into its own task after the change')
        ▸ script FAIL (test-plan-think-report.sh) exit=1 · 32s
        FAIL: /Users/jnun/Projects/sprint/docs/sprintbias/scripts/work.sh is 2892 lines, over its cap of 2750: delete or move code out instead of raising the cap
        ▸ script FAIL (test-policy.sh) exit=1 · 36s
      ▸ #655 100 FAIL lines: bounded at 40, one line counts the cut
        FAIL: 762 starts within seconds of 761's result
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 145s
              FAIL: a 24-task chain orders in under 2 s (expected 'yes', got 'no (1796377268.133784 - 1796377262.789941)')
              FAIL: golden differs under TZ=UTC (UPDATE_GOLDEN=1 rewrites it):
              FAIL: unvetted next/: the gate ran, then the worker (expected 'gate work', got 'gate work work')
              FAIL: plan think reads the Shape block (expected 'It reads the plan's Shape block')
              FAIL: /Users/jnun/Projects/sprint/docs/sprintbias/scripts/work.sh is 2892 lines, over its cap of 2750: delete or move code out instead of raising the cap
              FAIL: 762 starts within seconds of 761's result
        See docs/guides/running-tests.md

## Steps to reproduce

1. From the project root, run `bash docs/tests/test-work-parallel.sh` several times.
2. Compare a failing run's output with a passing one.

## Success criteria

- [ ] `bash docs/tests/test-work-parallel.sh` passes on every run.

## Notes

- 2026-12-04 · polish · 1 of 2 runs failed
- 2026-12-04 · polish · 1 of 2 runs failed
- 2026-12-04 · polish · 1 of 2 runs failed

# Bug 22: Flaky suite run: 2 scripts failed together and passed alone (polish)

**Severity:** LOW
**Created**: 2026-12-05

## Problem

2 scripts failed together in one suite run (polish), then each passed alone. Several scripts failing at once and passing alone points at the run, not each script: a busy machine, a shared port, file or clock. Find what they share and fix it once.

- `bash docs/tests/test-live-progress.sh` · exited 1 · FAIL: pty_run timed out after 120s: bash '/Users/jnun/Projects/sprint/docs/tests/test-live-progress.sh' --inner
- `bash docs/tests/test-run-all.sh` · exited 1 · FAIL: exits 1 well before the cap, the running hang's tree stopped (rc=1, 998s)

## Steps to reproduce

1. From the project root, run the full suite on a busy machine (several runs at once).
2. Run each script above alone and compare its output with the suite's.

## Success criteria

- [ ] The full suite passes on every run with these scripts in it.

## Notes

- 2026-12-05 01:06 · polish · 1 of 2 runs failed · 2 scripts failed in the run · bash docs/tests/test-live-progress.sh, bash docs/tests/test-run-all.sh


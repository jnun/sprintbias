# Bug 9: On Debian, test-work-resume.sh Test 8 fails 4 checks: no landing step lines printed

**Severity:** MEDIUM
**Created**: 2026-11-25

## Problem

In a Debian container, `bash docs/tests/test-work-resume.sh` fails four Test 8
checks: work prints no landing step lines (Proof, Checks, Breaker, Audit,
Excellence), sequential or parallel, and the "nothing to audit" line is
missing. The same script passes all checks on macOS. They should pass on both.

## Steps to reproduce

1. From the repo root, run the Linux recipe in `docs/guides/running-tests.md`
   (## Linux Before a Release) with `bash docs/tests/test-work-landing.sh` in
   place of `run-all.sh`.
2. Read the output for `FAIL:`.

## Success criteria

- [ ] `bash docs/tests/test-work-landing.sh` reports 0 failed in the Debian
  container, as on macOS.

## Notes

Test 8 moved to `docs/tests/test-work-landing.sh` (#656); the run below was
of `test-work-resume.sh` before the split.

Failing checks (2026-11-25, `debian:bookworm-slim`):

- order: proof, checks, breaker, audit, excellence (expected 'Proof Checks Breaker Audit Excellence', got '')
- format: every step line reads <mark> <Step>: <result> — <detail> (expected '5', got '0')
- parallel: the same order for each task (got '')
- nothing to audit: the audit reads skipped (missing: · Audit: skipped — Can't scope this task's changes)

Found while building task 639; the failures stay with task 639's process
changes reverted, so they come from elsewhere.
